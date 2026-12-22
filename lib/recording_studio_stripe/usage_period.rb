# frozen_string_literal: true

module RecordingStudioStripe
  class UsagePeriod
    attr_reader :root_recording, :meter, :starts_at, :ends_at

    def self.for(root_recording:, meter:, subscription_type: nil)
      subscription = Subscription.current_for(
        root_recording_id: root_recording.id,
        subscription_type: subscription_type
      )
      product = subscription&.price&.product
      reset_period = product&.reset_period(meter.name) || "month"
      window = ResetWindow.for(subscription: subscription, reset_period: reset_period)
      new(root_recording: root_recording, meter: meter, starts_at: window.starts_at, ends_at: window.ends_at,
          subscription: subscription, subscription_type: subscription_type)
    end

    def initialize(root_recording:, meter:, starts_at:, ends_at:, subscription:, subscription_type: nil)
      @root_recording = root_recording
      @meter = meter
      @starts_at = starts_at
      @ends_at = ends_at
      @subscription = subscription
      @subscription_type = subscription_type.presence || subscription&.subscription_type
    end

    def included
      return 0 unless @subscription

      @subscription.price&.product&.included_quantity(meter.name).to_i
    end

    def purchased
      spendable_packs.sum(&:remaining_quantity).to_i
    end

    def pack_capacity
      live_packs.reject(&:credits_frozen?).sum { |pack| [pack.net_quantity, 0].max }.to_i
    end

    def unused_credits_for(purchase)
      return 0 unless purchase.status == AllowancePurchase::STATUS_ACTIVE && purchase.unexpired?

      usage_left = unburned_overflow
      credited_packs.each do |pack|
        net = pack.id == purchase.id ? purchase.open_quantity : pack.open_quantity
        consumed = [usage_left, net].min
        return net - consumed if pack.id == purchase.id

        usage_left -= consumed
      end
      purchase.open_quantity
    end

    def usage
      entries = UsageEntry
                .where(root_recording_id: root_recording.id, meter_id: meter.id)
                .where(recorded_at: starts_at...ends_at)
      typed_scope(entries, UsageEntry).sum(:quantity)
    end

    def remaining
      included_left = [included - usage, 0].max
      [included_left + purchased - unburned_overflow, 0].max
    end

    def consume_packs!(quantity)
      left = quantity.to_i
      return if left <= 0

      fifo_packs.each do |pack|
        break if left <= 0

        pack.lock!
        take = [left, pack.remaining_quantity].min
        next if take <= 0

        pack.update!(used_quantity: pack.used_quantity.to_i + take)
        left -= take
      end
    end

    private

    def unburned_overflow
      overflow = [usage - included, 0].max
      burned = credited_packs.sum { |pack| pack.used_quantity.to_i }
      [overflow - burned, 0].max
    end

    def pack_scope
      AllowancePurchase
        .where(root_recording_id: root_recording.id, meter_id: meter.id)
        .where(status: AllowancePurchase::STATUS_ACTIVE)
        .where("expires_at IS NULL OR expires_at > ?", Time.current)
    end

    def live_packs
      typed_scope(pack_scope, AllowancePurchase).order(fifo_order)
    end

    def credited_packs
      live_packs
    end

    def spendable_packs
      live_packs.select(&:spendable?)
    end

    def fifo_packs
      typed_scope(pack_scope, AllowancePurchase)
        .where(credits_frozen: false)
        .order(fifo_order)
        .select(&:spendable?)
    end

    def fifo_order
      Arel.sql("expires_at ASC NULLS LAST, created_at ASC, id ASC")
    end

    def typed_scope(scope, model)
      return scope if @subscription_type.blank?
      return scope unless model.column_names.include?("subscription_type")

      scope.where(subscription_type: [@subscription_type, nil, ""])
    end
  end
end
