# frozen_string_literal: true

module RecordingStudioStripe
  class UpdateComplimentaryPlan
    def self.call(product:, name:, description: nil, subscription_type: nil, paywall_names: [], limits: {},
                  included: {})
      new(
        product: product,
        name: name,
        description: description,
        subscription_type: subscription_type,
        paywall_names: paywall_names,
        limits: limits,
        included: included
      ).call
    end

    def initialize(product:, name:, description:, subscription_type:, paywall_names:, limits:, included:)
      @product = product
      @name = name
      @description = description
      @subscription_type = subscription_type
      @paywall_names = paywall_names
      @limits = limits
      @included = included
    end

    def call
      raise ComplimentaryPlan, Copy.t("alerts.complimentary_not_a_plan") unless @product&.complimentary?

      type = plan_type
      ApplicationRecord.transaction do
        @product.assign_attributes(
          name: @name,
          description: @description,
          subscription_type: type,
          kind: "plan",
          active: true,
          listed: false,
          complimentary: true,
          stripe_id: nil
        )
        @product.metadata = @product.metadata.to_h.stringify_keys.merge(
          "kind" => "plan",
          "subscription_type" => type
        )
        @product.assign_limits(@limits)
        @product.save!
        @product.assign_paywalls(@paywall_names)
        sync_price
      end
      @product
    end

    private

    def plan_type
      type = SubscriptionTypes.normalize(@subscription_type.presence || @product.subscription_type)
      raise InvalidPrice, Copy.t("alerts.complimentary_unknown_group") unless SubscriptionTypes.known?(type)

      type
    end

    def sync_price
      price = @product.prices.active.recurring.find_by(interval: "month") || @product.prices.build
      data = price.metadata.to_h.stringify_keys
      ComplimentaryPlanFields.meter_names.each { |name| data.delete("included_#{name}") }
      price.assign_attributes(
        stripe_id: nil,
        unit_amount: 0,
        currency: "usd",
        interval: "month",
        active: true,
        metadata: data.merge(ComplimentaryPlanFields.included_metadata(@included))
      )
      price.save!
    end
  end
end
