# frozen_string_literal: true

module RecordingStudioStripe
  # Builds an unsaved plan card from Admin form values. Never persists.
  class PlanCardPreview
    def self.call(product:, name: nil, paywall_names: nil, subscription_type: nil, limits: nil,
                  included: nil, resets: nil, plan_card: nil, trial_days: nil, trial_unit_amount: nil)
      new(
        product: product,
        name: name,
        paywall_names: paywall_names,
        subscription_type: subscription_type,
        limits: limits,
        included: included,
        resets: resets,
        plan_card: plan_card,
        trial_days: trial_days,
        trial_unit_amount: trial_unit_amount
      ).product
    end

    def initialize(product:, name:, paywall_names:, subscription_type:, limits:, included:, resets:,
                   plan_card:, trial_days:, trial_unit_amount:)
      @product = product
      @name = name
      @paywall_names = paywall_names
      @subscription_type = subscription_type
      @limits = limits
      @included = included
      @resets = resets
      @plan_card = plan_card
      @trial_days = trial_days
      @trial_unit_amount = trial_unit_amount
    end

    def product
      PlanCardPreviewProduct.new(
        @product,
        name: preview_name,
        subscription_type: preview_type,
        metadata: preview_metadata,
        paywalls: preview_paywalls
      )
    end

    private

    def preview_name
      @name.nil? ? @product.name : @name.to_s
    end

    def preview_type
      SubscriptionTypes.normalize(@subscription_type.presence || @product.subscription_type)
    end

    def preview_metadata
      data = (@product.metadata || {}).deep_dup.deep_stringify_keys
      data["subscription_type"] = preview_type
      apply_limits(data)
      apply_meters(data)
      apply_plan_card(data)
      apply_trial(data)
      data
    end

    def apply_limits(data)
      return if @limits.nil?

      @limits.to_h.stringify_keys.each do |limit_name, value|
        next unless Limits.known?(limit_name)
        next unless Limits.fetch(limit_name).subscription_type == preview_type

        key = "limit_#{limit_name}"
        if value.blank?
          data.delete(key)
        else
          data[key] = value.to_i.to_s
        end
      end
    end

    def apply_meters(data)
      return if @included.nil? && @resets.nil?

      included_hash = @included.to_h.stringify_keys
      reset_hash = @resets.to_h.stringify_keys
      meter_names.each do |meter_name|
        apply_meter(data, meter_name, included_hash[meter_name], reset_hash[meter_name])
      end
    end

    def apply_meter(data, meter_name, included_value, reset_value)
      included_key = "included_#{meter_name}"
      reset_key = "reset_#{meter_name}"
      if included_value.blank? || included_value.to_i <= 0
        data.delete(included_key)
        data.delete(reset_key)
        return
      end

      data[included_key] = included_value.to_i.to_s
      period = reset_value.to_s
      data[reset_key] = ResetWindow::PERIODS.include?(period) ? period : "month"
    end

    def meter_names
      configured = RecordingStudioStripe.configuration.meters.to_h.keys.map(&:to_s)
      stored = ((@product.metadata || {}).stringify_keys.keys.filter_map do |key|
        key.delete_prefix("included_") if key.start_with?("included_")
      end)
      (configured | stored).uniq
    end

    def apply_plan_card(data)
      return if @plan_card.nil?

      data["plan_card"] = PlanCardSettings.normalize(@plan_card)
    end

    def apply_trial(data)
      return if @trial_days.nil? && @trial_unit_amount.nil?

      days = parse_int(@trial_days)
      amount = parse_int(@trial_unit_amount)
      if days.positive?
        data["trial_days"] = days.to_s
        data["trial_unit_amount"] = amount.to_s
      else
        data.delete("trial_days")
        data.delete("trial_unit_amount")
      end
    end

    def preview_paywalls
      return @product.paywalls.order(:name).to_a if @paywall_names.nil?

      selected = Array(@paywall_names).map(&:to_s).reject(&:blank?)
      Paywall.where(name: selected).order(:name).to_a
    end

    def parse_int(value)
      return 0 if value.blank?

      Integer(value)
    rescue ArgumentError, TypeError
      0
    end
  end
end
