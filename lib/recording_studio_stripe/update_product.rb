# frozen_string_literal: true

module RecordingStudioStripe
  class UpdateProduct
    include StripeRequest

    def self.call(product:, name:, description: nil, paywall_names: [], subscription_type: nil, limits: nil,
                  included: nil, resets: nil, plan_card: nil, trial_days: nil, trial_unit_amount: nil, listed: nil)
      new(
        product: product,
        name: name,
        description: description,
        paywall_names: paywall_names,
        subscription_type: subscription_type,
        limits: limits,
        included: included,
        resets: resets,
        plan_card: plan_card,
        trial_days: trial_days,
        trial_unit_amount: trial_unit_amount,
        listed: listed
      ).call
    end

    def initialize(product:, name:, description:, paywall_names:, subscription_type:, limits:, included:, resets:,
                   plan_card:, trial_days:, trial_unit_amount:, listed:)
      @product = product
      @name = name
      @description = description
      @paywall_names = paywall_names
      @subscription_type = subscription_type
      @limits = limits
      @included = included
      @resets = resets
      @plan_card = plan_card
      @trial_days = trial_days
      @trial_unit_amount = trial_unit_amount
      @listed = listed
    end

    def call
      raise ComplimentaryPlan, Copy.t("alerts.complimentary_no_stripe") if @product&.complimentary?

      type = SubscriptionTypes.normalize(@subscription_type.presence || @product.subscription_type)
      @product.assign_attributes(name: @name, description: @description, subscription_type: type)
      @product.listed = @listed unless @listed.nil?
      @product.metadata = @product.metadata.merge("subscription_type" => type)
      @product.assign_limits(@limits)
      @product.assign_meter_allowances(@included, @resets)
      @product.assign_plan_card(@plan_card)
      assign_trial
      update_stripe(type)
      @product.save!
      @product.assign_paywalls(@paywall_names)
      @product
    end

    private

    def assign_trial
      return unless @product.plan?
      return if @trial_days.nil? && @trial_unit_amount.nil?

      AssignTrial.call(product: @product, days: @trial_days, unit_amount: @trial_unit_amount)
    end

    def update_stripe(type)
      return if RecordingStudioStripe.configuration.local_mode?

      stripe_product = Client.current.v1.products.retrieve(@product.stripe_id)
      existing = stringify_metadata(stripe_get(stripe_product, :metadata))
      Client.current.v1.products.update(
        @product.stripe_id,
        {
          name: @name,
          description: @description,
          metadata: stripe_metadata(type, existing)
        }
      )
    end

    def stripe_metadata(type, existing)
      data = existing.merge("kind" => @product.kind, "subscription_type" => type)
      Limits.all.each do |definition|
        quantity = @product.limit_quantity(definition.name)
        data["limit_#{definition.name}"] = quantity.positive? ? quantity.to_s : ""
      end
      merge_meter_metadata(data)
      merge_trial_metadata(data)
      data
    end

    def merge_meter_metadata(data)
      names = (@product.meter_metadata.keys + data.keys).filter_map do |key|
        if key.start_with?("included_")
          key.delete_prefix("included_")
        elsif key.start_with?("reset_")
          key.delete_prefix("reset_")
        end
      end.uniq
      names.each do |name|
        quantity = @product.included_quantity(name)
        data["included_#{name}"] = quantity.positive? ? quantity.to_s : ""
        data["reset_#{name}"] = quantity.positive? ? @product.reset_period(name) : ""
      end
    end

    def merge_trial_metadata(data)
      trial = Trial.for(@product)
      if trial.offered?
        data["trial_days"] = trial.days.to_s
        data["trial_unit_amount"] = trial.unit_amount.to_s
      else
        data["trial_days"] = ""
        data["trial_unit_amount"] = ""
      end
    end
  end
end
