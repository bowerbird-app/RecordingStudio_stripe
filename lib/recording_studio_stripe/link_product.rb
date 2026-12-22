# frozen_string_literal: true

module RecordingStudioStripe
  class LinkProduct
    include StripeRequest

    def self.call(stripe_id:, kind: nil, paywall_names: [], subscription_type: nil, limits: {}, plan_card: nil,
                  included: {}, resets: {}, trial_days: nil, trial_unit_amount: nil, listed: false, description: nil)
      new(
        stripe_id: stripe_id,
        kind: kind,
        paywall_names: paywall_names,
        subscription_type: subscription_type,
        limits: limits,
        included: included,
        resets: resets,
        plan_card: plan_card,
        trial_days: trial_days,
        trial_unit_amount: trial_unit_amount,
        listed: listed,
        description: description
      ).call
    end

    def initialize(stripe_id:, kind:, paywall_names:, subscription_type:, limits:, included:, resets:, plan_card:,
                   trial_days:, trial_unit_amount:, listed:, description:)
      @stripe_id = stripe_id.to_s
      @kind = kind
      @paywall_names = paywall_names
      @subscription_type = subscription_type
      @limits = limits
      @included = included
      @resets = resets
      @plan_card = plan_card
      @trial_days = trial_days
      @trial_unit_amount = trial_unit_amount
      @listed = listed
      @description = description
    end

    def call
      if @stripe_id.blank?
        raise InvalidPrice, Copy.t("admin.alerts.pick_stripe_product", default: "Pick a Stripe product.")
      end
      raise AlreadyLinked if Product.exists?(stripe_id: @stripe_id)

      stripe_product = StripeCatalog.retrieve_product(@stripe_id)
      @kind = resolve_kind(stripe_product)
      raise InvalidPrice, "Kind must be plan or allowance" unless Product::KINDS.include?(@kind)

      type = SubscriptionTypes.normalize(@subscription_type)
      raise InvalidPrice, "Unknown plan group" if @kind == "plan" && !SubscriptionTypes.known?(type)

      product = build_product(stripe_product, type)
      product.save!
      product.assign_paywalls(@paywall_names)
      assign_trial(product)
      push_metadata(product, stripe_product)
      StripeCatalog.import_prices(product)
      product
    rescue ActiveRecord::RecordNotUnique, ActiveRecord::RecordInvalid => e
      raise AlreadyLinked if linked_twice?(e)

      raise
    end

    private

    def resolve_kind(stripe_product)
      return @kind.to_s if @kind.present?

      StripeCatalog.kind_for(@stripe_id, metadata: stripe_get(stripe_product, :metadata))
    end

    def build_product(stripe_product, type)
      metadata = stringify_metadata(stripe_get(stripe_product, :metadata))
      metadata["kind"] = @kind
      metadata["subscription_type"] = type
      product = Product.new(
        stripe_id: @stripe_id,
        name: stripe_get(stripe_product, :name).to_s,
        description: stripe_get(stripe_product, :description).presence || @description,
        kind: @kind,
        active: stripe_get(stripe_product, :active) != false,
        listed: @listed,
        subscription_type: type,
        metadata: metadata
      )
      product.assign_limits(@limits)
      product.assign_meter_allowances(@included, @resets)
      product.assign_plan_card(@plan_card)
      product
    end

    def assign_trial(product)
      return unless product.plan?
      return if @trial_days.nil? && @trial_unit_amount.nil?

      AssignTrial.call(product: product, days: @trial_days, unit_amount: @trial_unit_amount)
    end

    def push_metadata(product, stripe_product)
      data = stringify_metadata(stripe_get(stripe_product, :metadata))
      data["kind"] = product.kind
      data["subscription_type"] = product.subscription_type
      product.limit_metadata.each { |key, value| data[key] = value }
      product.meter_metadata.each { |key, value| data[key] = value }
      write_trial_metadata(product, data)
      Client.current.v1.products.update(product.stripe_id, { metadata: data })
    end

    def write_trial_metadata(product, data)
      return unless product.plan?
      return if @trial_days.nil? && @trial_unit_amount.nil?

      trial = Trial.for(product)
      if trial.offered?
        data["trial_days"] = trial.days.to_s
        data["trial_unit_amount"] = trial.unit_amount.to_s
      else
        data.delete("trial_days")
        data.delete("trial_unit_amount")
      end
    end

    def linked_twice?(error)
      return true if error.is_a?(ActiveRecord::RecordNotUnique)

      error.record.is_a?(Product) && error.record.errors[:stripe_id].any?
    end
  end
end
