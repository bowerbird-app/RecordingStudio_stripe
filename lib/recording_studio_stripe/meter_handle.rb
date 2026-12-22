# frozen_string_literal: true

module RecordingStudioStripe
  class MeterHandle
    attr_reader :root_recording, :meter

    def initialize(root_recording:, meter:, subscription_type: nil)
      @root_recording = root_recording
      @meter = meter
      @subscription_type = subscription_type
    end

    def included
      period.included
    end

    def purchased
      period.pack_capacity
    end

    def usage
      period.usage
    end

    def remaining
      period.remaining
    end

    def available?(quantity)
      remaining >= quantity.to_i
    end

    def record(quantity, idempotency_key: nil, recorded_at: Time.current, usage_key: nil,
               source_quantity: nil, credit_rate: nil, breakdown: nil)
      RecordingStudioStripe::RecordUsage.call(
        root_recording: root_recording,
        meter: meter,
        quantity: quantity,
        idempotency_key: idempotency_key,
        recorded_at: recorded_at,
        subscription_type: @subscription_type,
        usage_key: usage_key,
        source_quantity: source_quantity,
        credit_rate: credit_rate,
        breakdown: breakdown
      )
    end

    def record_credits(amount:, breakdown:, idempotency_key:)
      RecordCredits.call(handle: self, amount:, breakdown:, idempotency_key:)
    end

    def usage_display
      attrs = RecordingStudioStripe.configuration.meters.to_h.stringify_keys[meter.name.to_s]
      mode = attrs.to_h.stringify_keys["display"].presence&.to_s || "count"
      return mode if Limits::Definition::DISPLAYS.include?(mode)

      raise ArgumentError, "display for meter #{meter.name} must be \"count\" or \"percent\"."
    end

    def credits_available?(minimum:)
      count = RecordCredits.positive_integer(minimum, "minimum")
      remaining >= count
    end

    def spend(quantity, idempotency_key: nil, recorded_at: Time.current, usage_key: nil,
              source_quantity: nil, credit_rate: nil)
      RecordUsage.guard_credits_meter!(
        meter: meter,
        usage_key: usage_key,
        source_quantity: source_quantity,
        credit_rate: credit_rate
      )
      UsageEntry.transaction do
        AdvisoryLock.hold(UsageEntry.connection, "#{root_recording.id}:meter:#{meter.name}")
        if idempotency_key.present?
          existing = UsageEntry.find_by(
            root_recording_id: root_recording.id,
            idempotency_key: idempotency_key
          )
          return existing if existing
        end
        raise MeterLimitReached.new(handle: self) unless available?(quantity)

        burn_packs!(quantity)
        record(
          quantity,
          idempotency_key: idempotency_key,
          recorded_at: recorded_at,
          usage_key: usage_key,
          source_quantity: source_quantity,
          credit_rate: credit_rate
        )
      end
    end

    private

    def burn_packs!(quantity)
      current = period
      included_left = [current.included - current.usage, 0].max
      overflow = [quantity.to_i - included_left, 0].max
      current.consume_packs!(overflow)
    end

    def period
      UsagePeriod.for(
        root_recording: root_recording,
        meter: meter,
        subscription_type: @subscription_type
      )
    end
  end
end
