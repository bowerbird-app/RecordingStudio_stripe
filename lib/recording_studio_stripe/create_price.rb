# frozen_string_literal: true

module RecordingStudioStripe
  class CreatePrice
    def self.call(product:, unit_amount:, currency: "usd", interval: nil, metadata: {})
      new(product: product, unit_amount: unit_amount, currency: currency, interval: interval, metadata: metadata).call
    end

    def initialize(product:, unit_amount:, currency:, interval:, metadata:)
      @product = product
      @unit_amount = parse_unit_amount(unit_amount)
      @currency = currency.to_s
      @interval = interval.presence
      @metadata = metadata.stringify_keys
    end

    def call
      raise ComplimentaryPlan, Copy.t("alerts.complimentary_no_extra_price") if @product&.complimentary?

      validate_interval!
      stripe_id = create_stripe_id
      Price.create!(
        stripe_id: stripe_id,
        product: @product,
        unit_amount: @unit_amount,
        currency: @currency,
        interval: @interval,
        metadata: @metadata
      )
    end

    private

    def validate_interval!
      return if @interval.blank? || PlanIntervals::INTERVALS.include?(@interval)

      raise InvalidPrice, "Interval must be week, month, or year."
    end

    def parse_unit_amount(value)
      Integer(value)
    rescue ArgumentError, TypeError
      raise InvalidPrice, "Amount must be a whole number of cents."
    end

    def create_stripe_id
      return "price_local_#{SecureRandom.hex(6)}" if RecordingStudioStripe.configuration.local_mode?

      params = {
        product: @product.stripe_id,
        unit_amount: @unit_amount,
        currency: @currency,
        metadata: @metadata
      }
      params[:recurring] = { interval: @interval } if @interval.present?
      Client.current.v1.prices.create(params).id
    end
  end
end
