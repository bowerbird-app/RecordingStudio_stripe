# frozen_string_literal: true

module RecordingStudioStripe
  class Error < StandardError; end

  # Raised when a Stripe call or screen needs keys that are not set.
  class NotConfigured < Error; end
  class MissingStripeKey < NotConfigured; end
  class MissingWebhookSecret < Error; end
  class Forbidden < Error; end
  class InvalidPrice < Error; end

  class AlreadyLinked < Error
    def initialize(message = nil)
      super(message || Copy.t("admin.alerts.already_linked", default: "That Stripe product is already linked."))
    end
  end

  class NoSubscription < Error; end
  class NoCustomer < Error; end
  class ComplimentaryPlan < Error; end

  class PlanLimitReached < Error
    attr_reader :handle

    def initialize(handle:)
      @handle = handle
      super(user_message)
    end

    def user_message
      return Copy.t("errors.per_item") if handle.per_item?

      label = handle.label.downcase
      return Copy.t("errors.pick_plan_to_add", label: label) if handle.included <= 0
      return cap_message(label) unless on_a_plan?

      Copy.t(
        "errors.plan_includes",
        plan: plan_label,
        count: included_words,
        label: label,
        relief: relief
      )
    end

    private

    def plan_label
      handle.product&.name.presence || Copy.t("errors.this_plan")
    end

    def on_a_plan?
      handle.respond_to?(:product) && handle.product&.plan?
    end

    def cap_message(label)
      Copy.t("errors.cap_is", count: included_words, label: label, relief: relief)
    end

    def included_words
      return handle.display_quantity(handle.included) if handle.respond_to?(:unit) && handle.unit == "bytes"

      handle.included
    end

    def relief
      return Copy.t("errors.relief_quantity") if handle.respond_to?(:quantity?) && handle.quantity?

      Copy.t("errors.relief_count")
    end
  end

  class MeterLimitReached < Error
    attr_reader :handle

    def initialize(handle:)
      @handle = handle
      super(user_message)
    end

    def user_message
      Copy.t("errors.meter_spent", label: handle.meter.label.downcase)
    end
  end

  class DeferredWebhook < Error; end

  # Stripe sent a record before the one it depends on. The webhook returns 503
  # and is not stored, so Stripe retries. These are logged, not error-reported.
  class OrderingRace < DeferredWebhook; end

  class AmbiguousSubscriptionLine < Error
    attr_reader :meter

    def initialize(meter:)
      @meter = meter
      super("More than one live plan includes #{meter}. Use billing.line to spend on one plan.")
    end
  end

  class SubscriptionLineRequired < Error
    attr_reader :meter

    def initialize(meter:)
      @meter = meter
      super("Cannot determine which subscription line should spend #{meter}. Use billing.line(:type).")
    end
  end
end
