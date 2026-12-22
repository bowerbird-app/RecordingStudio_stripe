# frozen_string_literal: true

module RecordingStudioStripe
  # In-memory stand-in for a plan Product. The public card reads these methods.
  # Nothing here writes to the database or Stripe.
  class PlanCardPreviewProduct < SimpleDelegator
    def initialize(product, name:, subscription_type:, metadata:, paywalls:)
      super(product)
      @name = name
      @subscription_type = subscription_type
      @metadata = metadata
      @paywalls = paywalls
    end

    attr_reader :name, :subscription_type, :metadata, :paywalls

    def plan_card_settings
      raw = (metadata || {})["plan_card"]
      return {} unless raw.is_a?(Hash)

      raw.stringify_keys
    end

    def card_title
      plan_card_settings["title"].presence
    end

    def display_title
      card_title || name
    end

    def card_subtitle
      plan_card_settings["subtitle"].presence
    end

    def limit_quantity(limit_name)
      (metadata || {})["limit_#{limit_name}"].to_i
    end

    def included_quantity(meter_name)
      (metadata || {})["included_#{meter_name}"].to_i
    end

    def trial
      Trial.for(self)
    end
  end
end
