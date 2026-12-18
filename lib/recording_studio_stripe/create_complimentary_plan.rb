# frozen_string_literal: true

module RecordingStudioStripe
  class CreateComplimentaryPlan
    def self.call(name:, description: nil, subscription_type: nil, paywall_names: [], limits: {}, included: {})
      new(
        name: name,
        description: description,
        subscription_type: subscription_type,
        paywall_names: paywall_names,
        limits: limits,
        included: included
      ).call
    end

    def initialize(name:, description:, subscription_type:, paywall_names:, limits:, included:)
      @name = name
      @description = description
      @subscription_type = subscription_type
      @paywall_names = paywall_names
      @limits = limits
      @included = included
    end

    def call
      type = plan_type
      ApplicationRecord.transaction do
        product = build_product(type)
        product.save!
        product.assign_paywalls(@paywall_names)
        create_price(product)
        product
      end
    end

    private

    def plan_type
      type = SubscriptionTypes.normalize(@subscription_type)
      raise InvalidPrice, Copy.t("alerts.complimentary_unknown_group") unless SubscriptionTypes.known?(type)

      type
    end

    def build_product(type)
      product = Product.new(
        stripe_id: nil,
        complimentary: true,
        name: @name,
        description: @description,
        kind: "plan",
        active: true,
        listed: false,
        subscription_type: type,
        metadata: { "kind" => "plan", "subscription_type" => type }
      )
      product.assign_limits(@limits)
      product
    end

    def create_price(product)
      Price.create!(
        product: product,
        stripe_id: nil,
        unit_amount: 0,
        currency: "usd",
        interval: "month",
        active: true,
        metadata: ComplimentaryPlanFields.included_metadata(@included)
      )
    end
  end
end
