# frozen_string_literal: true

module RecordingStudioStripe
  module ApplicationHelper
    include ActionForm
    include AdminLimitHelper

    def stripe_limit_action_destination(handle)
      raw = handle.action_url if handle.respond_to?(:action_url)
      if raw.respond_to?(:call)
        raw.arity.zero? ? raw.call : raw.call(self)
      elsif raw.present?
        raw.to_s
      elsif handle.action.to_s == "upgrade"
        stripe_plans_href
      end
    end

    def stripe_plans_href
      return main_app.plans_path if respond_to?(:main_app) && main_app.respond_to?(:plans_path)
      return plans_path if respond_to?(:plans_path)

      "/plans"
    rescue NoMethodError
      "/plans"
    end

    def stripe_quantity_label(quantity)
      PlanFeatures.quantity_label(quantity)
    end

    def stripe_interval_label(interval)
      key = { "year" => "year", "week" => "week" }.fetch(interval.to_s, "month")
      Copy.t("intervals.names.#{key}")
    end

    def stripe_plan_intervals(products, intervals: nil)
      PlanIntervals.offered(products, intervals: intervals)
    end

    def stripe_plan_feature_lines(product, price)
      PlanFeatures.for(product, price)
    end

    def stripe_plan_inclusion_lines(product, price)
      stripe_plan_feature_lines(product, price).map(&:text)
    end

    def stripe_usage_action(handle)
      return unless UsageMeterComponent.needs_action?(handle)

      stripe_limit_action(handle)
    end

    def stripe_limit_action(handle)
      return unless handle.respond_to?(:action)

      kind = handle.action.presence
      return if kind.blank?

      destination = stripe_limit_action_destination(handle)
      return if destination.blank?

      render stripe_limit_action_button(handle, kind, destination)
    end

    def stripe_limit_action_button(handle, kind, destination)
      label = handle.action_label.presence || Copy.t("actions.#{kind}")
      verb = handle.action_method.to_s.downcase if handle.respond_to?(:action_method)
      options = { text: label, style: :primary, size: :sm }
      if verb.present? && verb != "get"
        FlatPack::Button::Component.new(**options, url: destination, method: verb.to_sym)
      else
        FlatPack::Button::Component.new(**options, href: destination)
      end
    end

    def stripe_card_stack(*parts)
      render FlatPack::Collection::Component.new(as: :list, layout: :stack, gap: :md, class: "h-full") do |stack|
        parts.compact.each { |part| stack.with_item { part } }
      end
    end

    def billing_subtitle(lines)
      active = Array(lines).select(&:subscribed?)
      return Copy.t("billing.nothing_to_charge") if active.empty?
      return single_line_subtitle(active.first.subscription) if active.size == 1

      names = active.filter_map { |line| line.subscription.price&.product&.display_title }
      Copy.t("billing.on_plans", names: names.to_sentence)
    end

    def single_line_subtitle(subscription)
      return trial_subtitle(subscription) if subscription.trialing?

      Copy.t("billing.on_plan", name: subscription.price&.product&.display_title)
    end

    def trial_subtitle(subscription)
      date = subscription.current_period_end
      return Copy.t("billing.on_plan", name: subscription.price&.product&.display_title) unless date

      price = subscription.price
      labeled_date = Copy.long_date(date)
      return Copy.t("billing.trial_until", date: labeled_date) unless price

      amount = Copy.t(
        "intervals.amount",
        amount: price.formatted_amount,
        interval: stripe_interval_label(price.interval)
      )
      Copy.t("billing.trial_until_then", date: labeled_date, amount: amount)
    end

    def usage_subtitle(lines)
      active = Array(lines).select(&:subscribed?)
      return Copy.t("usage.resets_when_paid") if active.empty?

      ends = active.filter_map { |line| line.subscription&.current_period_end }.uniq
      return Copy.t("usage.resets_each_period") unless ends.size == 1 && ends.first

      Copy.t("usage.resets_on", date: Copy.long_date(ends.first))
    end

    def billing_line_meters(line)
      handles = RecordingStudioStripe::Meter.order(:name).map { |meter| line.meter(meter.name) }
      return handles unless RecordingStudioStripe::SubscriptionTypes.configured?

      handles.select { |handle| handle.included.positive? || handle.purchased.positive? || handle.usage.positive? }
    end

    def billing_line_limits(line)
      RecordingStudioStripe::Limits.for_subscription_type(line.subscription_type).filter_map do |definition|
        next if definition.per_item?

        handle = line.limit(definition.name)
        handle if handle.included.positive? || handle.used.positive? || handle.action.present?
      end
    end

    def usage_in_use?(billing)
      return false unless billing.subscribed?

      billing.active_lines.any? { |line| line_has_recorded_usage?(line) }
    end

    def line_has_recorded_usage?(line)
      billing_line_meters(line).any? { |handle| handle.usage.positive? } ||
        billing_line_limits(line).any? { |handle| handle.used.positive? }
    end

    def limit_field_value(name)
      submitted = params.dig(:limits, name)
      return submitted unless submitted.nil?
      return unless defined?(@product) && @product

      quantity = @product.limit_quantity(name)
      quantity.positive? ? quantity.to_s : nil
    end

    def included_field_value(name)
      submitted = params.dig(:included, name)
      return submitted unless submitted.nil?
      return unless defined?(@product) && @product

      quantity = @product.included_quantity(name)
      quantity.positive? ? quantity.to_s : nil
    end

    def reset_field_value(name)
      submitted = params.dig(:reset, name)
      return submitted unless submitted.nil?
      return "month" unless defined?(@product) && @product

      @product.reset_period(name)
    end

    def stripe_plan_card_open?(product)
      return false unless product.respond_to?(:plan_card_settings)

      settings = product.plan_card_settings
      Array(settings["hide"]).any? || Array(settings["order"]).any? || Array(settings["extras"]).any?
    end

    def stripe_plan_card_extra_rows(settings)
      rows = Array(settings.to_h.stringify_keys["extras"]).map { |extra| extra.to_h.stringify_keys }
      rows + [{}]
    end
  end
end
