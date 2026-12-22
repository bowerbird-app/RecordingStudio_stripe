# frozen_string_literal: true

require "recording_studio"
require "recording_studio_accessible"
require "stripe"

require "recording_studio_stripe/version"
require "recording_studio_stripe/copy"
require "recording_studio_stripe/errors"
require "recording_studio_stripe/webhook_secret"
require "recording_studio_stripe/stripe_request"
require "recording_studio_stripe/engine"
require "recording_studio_stripe/configuration"
require "recording_studio_stripe/site_admin_recording"
require "recording_studio_stripe/subscription_types"
require "recording_studio_stripe/limits"
require "recording_studio_stripe/limits/byte_units"
require "recording_studio_stripe/limit_handle"
require "recording_studio_stripe/advisory_lock"
require "recording_studio_stripe/plan_limit_guard"
require "recording_studio_stripe/plan_limit_rescue"
require "recording_studio_stripe/assign_subscription_types"
require "recording_studio_stripe/billable"
require "recording_studio_stripe/admin_support"
require "recording_studio_stripe/client"
require "recording_studio_stripe/usage_tariff"
require "recording_studio_stripe/usage_spending"
require "recording_studio_stripe/meter_line"
require "recording_studio_stripe/billing"
require "recording_studio_stripe/meter_handle"
require "recording_studio_stripe/reset_window"
require "recording_studio_stripe/usage_period"
require "recording_studio_stripe/record_usage"
require "recording_studio_stripe/credit_breakdown"
require "recording_studio_stripe/record_credits"
require "recording_studio_stripe/credit_rates"
require "recording_studio_stripe/compare_prices"
require "recording_studio_stripe/plan_loss"
require "recording_studio_stripe/plan_downgrade"
require "recording_studio_stripe/plan_change"
require "recording_studio_stripe/ensure_customer"
require "recording_studio_stripe/start_checkout"
require "recording_studio_stripe/pending_checkout"
require "recording_studio_stripe/start_portal_session"
require "recording_studio_stripe/trial_fee_invoice"
require "recording_studio_stripe/invoice_snapshot"
require "recording_studio_stripe/prices_pending"
require "recording_studio_stripe/invoice_payment"
require "recording_studio_stripe/domain_events"
require "recording_studio_stripe/complimentary_retirement"
require "recording_studio_stripe/apply_subscription"
require "recording_studio_stripe/apply_allowance"
require "recording_studio_stripe/allowance_credit_revocation"
require "recording_studio_stripe/allowance_charge"
require "recording_studio_stripe/change_plan"
require "recording_studio_stripe/schedule_downgrade"
require "recording_studio_stripe/cancel_subscription"
require "recording_studio_stripe/resume_subscription"
require "recording_studio_stripe/clear_scheduled_change"
require "recording_studio_stripe/cancel_plan"
require "recording_studio_stripe/live_subscription"
require "recording_studio_stripe/process_webhook"
require "recording_studio_stripe/upsert_product"
require "recording_studio_stripe/upsert_price"
require "recording_studio_stripe/stripe_catalog"
require "recording_studio_stripe/link_product"
require "recording_studio_stripe/sync_product"
require "recording_studio_stripe/create_product"
require "recording_studio_stripe/update_product"
require "recording_studio_stripe/create_price"
require "recording_studio_stripe/update_price"
require "recording_studio_stripe/complimentary_plan_fields"
require "recording_studio_stripe/create_complimentary_plan"
require "recording_studio_stripe/update_complimentary_plan"
require "recording_studio_stripe/grant_complimentary_plan"
require "recording_studio_stripe/revoke_complimentary_plan"
require "recording_studio_stripe/trial"
require "recording_studio_stripe/assign_trial"
require "recording_studio_stripe/paywall_policy"
require "recording_studio_stripe/register_paywall_actions"
require "recording_studio_stripe/catalog"
require "recording_studio_stripe/gate_catalog"
require "recording_studio_stripe/plan_card_options"
require "recording_studio_stripe/plan_card_settings"
require "recording_studio_stripe/plan_card_rows"
require "recording_studio_stripe/plan_card_preview_product"
require "recording_studio_stripe/plan_card_preview"
require "recording_studio_stripe/plan_feature_candidates"
require "recording_studio_stripe/plan_features"
require "recording_studio_stripe/plan_intervals"
require "recording_studio_stripe/plan_interval_pills"
require "recording_studio_stripe/plan_card_display"
require "recording_studio_stripe/seed_demo_catalog"
require "recording_studio_stripe/testing/client"
require "recording_studio_stripe/admin/catalogue_access"
require "recording_studio_stripe/admin/definitions"
require "recording_studio_stripe/admin/limit_params"
require "recording_studio_stripe/admin/registration"

module RecordingStudioStripe
  class << self
    def configuration
      @configuration ||= Configuration.new
    end

    def configure
      yield(configuration) if block_given?
    end

    def configured?
      configuration.configured?
    end

    def webhook_configured?
      configuration.webhook_configured?
    end

    def usage_cost(key)
      UsageTariff.rate(key)
    end

    def register_limit_usage(name, &)
      configuration.register_limit_usage(name, &)
    end

    def site_admin_recording_for(controller = nil)
      SiteAdminRecording.for(controller)
    end

    def accessible_loaded?
      defined?(::RecordingStudioAccessible)
    end

    def register_capabilities!
      return if @capabilities_registered

      RecordingStudio.register_capability(
        :stripe,
        recording_methods: RecordingBilling,
        source: Billable
      )
      RecordingStudio.register_capability(
        :stripe_admin,
        source: AdminSupport
      )
      @capabilities_registered = true
    end
  end
end

RecordingStudioStripe.register_capabilities!
