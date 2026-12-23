# frozen_string_literal: true

require "test_helper"

class ConfigurationTest < Minitest::Test
  def setup
    @configuration = RecordingStudioStripe::Configuration.new
  end

  def test_merge_updates_known_attributes
    @configuration.merge!(secret_key: "sk_test", success_path: "/done")

    assert_equal "sk_test", @configuration.secret_key
    assert_equal "/done", @configuration.success_path
  end

  def test_merge_ignores_unknown_keys
    @configuration.merge!(unknown_key: "ignored", success_path: "/kept")

    refute_respond_to @configuration, :unknown_key
    assert_equal "/kept", @configuration.success_path
  end

  def test_merge_with_non_enumerable_is_noop
    original = @configuration.to_h

    @configuration.merge!(nil)

    assert_equal original[:success_path], @configuration.success_path
  end

  def test_initialize_uses_environment_secret_key
    previous_value = ENV.fetch("STRIPE_SECRET_KEY", nil)
    ENV["STRIPE_SECRET_KEY"] = "env-token"

    configuration = RecordingStudioStripe::Configuration.new

    assert_equal "env-token", configuration.secret_key
    refute_predicate configuration, :local_mode?
    assert configuration.stripe_configured?
  ensure
    ENV["STRIPE_SECRET_KEY"] = previous_value
  end

  def test_merge_accepts_string_keys
    @configuration.merge!("secret_key" => "string-key", "success_path" => "/string")

    assert_equal "string-key", @configuration.secret_key
    assert_equal "/string", @configuration.success_path
  end

  def test_to_h_reports_registered_hook_counts
    @configuration.hooks.before_initialize { nil }
    @configuration.hooks.before_initialize { nil }
    @configuration.hooks.after_service { nil }

    result = @configuration.to_h

    assert_equal 2, result.fetch(:hooks_registered).fetch(:before_initialize)
    assert_equal 1, result.fetch(:hooks_registered).fetch(:after_service)
    assert_equal "[set]", result[:secret_key] if @configuration.secret_key.present?
  end

  def test_configure_without_block_is_safe
    RecordingStudioStripe.configure

    assert_kind_of RecordingStudioStripe::Configuration, RecordingStudioStripe.configuration
  end

  def test_prices_pending_hold_defaults
    assert_equal 1.day, @configuration.prices_pending_alert_after
    assert_equal 3.days, @configuration.prices_pending_max_hold
  end

  def test_default_meters_are_empty
    assert_equal({}, @configuration.meters)
  end

  def test_default_usage_costs_are_empty
    assert_equal({}, @configuration.usage_costs)
    assert_includes @configuration.to_h.keys, :usage_costs
  end

  def test_usage_costs_reject_invalid_values_and_keep_the_previous_map
    @configuration.usage_costs = { "web.brave" => 5 }

    assert_raises(ArgumentError) { @configuration.usage_costs = { "web.brave" => 0 } }
    assert_raises(ArgumentError) { @configuration.usage_costs = { "web.brave" => -2 } }
    assert_raises(ArgumentError) { @configuration.usage_costs = { "web.brave" => 5.0 } }
    assert_raises(ArgumentError) { @configuration.usage_costs = { web_brave: 5 } }
    assert_raises(ArgumentError) { @configuration.usage_costs = { "" => 1 } }
    assert_raises(ArgumentError) { @configuration.usage_costs = nil }
    assert_equal({ "web.brave" => 5 }, @configuration.usage_costs)
  end

  def test_default_paywalls_are_empty
    assert_equal({}, @configuration.paywalls)
    assert_includes @configuration.to_h.keys, :paywalls
  end

  def test_default_limits_are_empty
    assert_equal({}, @configuration.limits)
    assert_includes @configuration.to_h.keys, :limits
  end

  def test_default_subscription_types_are_empty
    assert_equal({}, @configuration.subscription_types)
    assert_includes @configuration.to_h.keys, :subscription_types
  end

  def test_default_limit_reached_path_is_nil
    assert_nil @configuration.limit_reached_path
    assert @configuration.allow_promotion_codes
    refute @configuration.automatic_tax
  end

  def test_default_usage_path_follows_mount_path
    assert_equal "/billing/usage", @configuration.usage_path

    @configuration.mount_path = "/pay"
    assert_equal "/pay/usage", @configuration.usage_path

    @configuration.usage_path = "/usage"
    assert_equal "/usage", @configuration.usage_path
  end

  def test_authenticate_config_defaults_to_nil
    assert_nil @configuration.authenticate
    @configuration.authenticate = -> { true }
    assert_equal true, @configuration.authenticate.call
  end

  def test_site_admin_recording_defaults_to_nil
    assert_nil @configuration.site_admin_recording
    callable = -> { :named }
    @configuration.site_admin_recording = callable
    assert_equal :named, @configuration.site_admin_recording.call
    @configuration.merge!(site_admin_recording: nil)
    assert_nil @configuration.site_admin_recording
  end

  def test_site_admin_recording_for_denies_when_unset_or_blank
    previous = RecordingStudioStripe.configuration.site_admin_recording
    RecordingStudioStripe.configuration.site_admin_recording = nil

    assert_nil RecordingStudioStripe.site_admin_recording_for

    RecordingStudioStripe.configuration.site_admin_recording = -> {}

    assert_nil RecordingStudioStripe.site_admin_recording_for
  ensure
    RecordingStudioStripe.configuration.site_admin_recording = previous
  end

  def test_site_admin_recording_for_instance_execs_a_zero_argument_callable
    previous = RecordingStudioStripe.configuration.site_admin_recording
    admin_controller = Class.new do
      def site_admin
        nil
      end
    end.new
    RecordingStudioStripe.configuration.site_admin_recording = -> { site_admin }

    assert_nil RecordingStudioStripe.site_admin_recording_for(admin_controller)
  ensure
    RecordingStudioStripe.configuration.site_admin_recording = previous
  end

  def test_site_admin_recording_for_passes_the_controller_to_an_arity_one_lambda
    previous = RecordingStudioStripe.configuration.site_admin_recording
    seen = nil
    admin_controller = Object.new
    RecordingStudioStripe.configuration.site_admin_recording = lambda { |controller|
      seen = controller
      nil
    }

    assert_nil RecordingStudioStripe.site_admin_recording_for(admin_controller)
    assert_same admin_controller, seen
  ensure
    RecordingStudioStripe.configuration.site_admin_recording = previous
  end

  def test_site_admin_recording_for_passes_keyword_controller
    previous = RecordingStudioStripe.configuration.site_admin_recording
    seen = nil
    admin_controller = Object.new
    RecordingStudioStripe.configuration.site_admin_recording = lambda { |controller:|
      seen = controller
      nil
    }

    assert_nil RecordingStudioStripe.site_admin_recording_for(admin_controller)
    assert_same admin_controller, seen
  ensure
    RecordingStudioStripe.configuration.site_admin_recording = previous
  end

  def test_public_plans_default_off_and_accept_a_path_or_callable
    refute @configuration.public_plans
    assert_nil @configuration.public_plans_signup_path

    @configuration.public_plans = true
    @configuration.public_plans_signup_path = "/users/sign_up"

    assert @configuration.public_plans
    assert_equal "/users/sign_up", @configuration.public_plans_signup_path

    signup = -> { "/users/sign_up" }
    @configuration.merge!(public_plans: false, public_plans_signup_path: signup)

    refute @configuration.public_plans
    assert_equal "/users/sign_up", signup.call
    assert_same signup, @configuration.public_plans_signup_path
  end

  def test_plans_background_image_defaults_to_nil
    assert_nil @configuration.plans_background_image

    @configuration.plans_background_image = "/plans-backdrop.svg"
    assert_equal "/plans-backdrop.svg", @configuration.plans_background_image

    @configuration.merge!(plans_background_image: nil)
    assert_nil @configuration.plans_background_image
  end

  def test_plans_title_and_subtitle_default_to_nil
    assert_nil @configuration.plans_title
    assert_nil @configuration.plans_subtitle

    @configuration.plans_title = "Studio plans"
    @configuration.plans_subtitle = "Pick a seat."
    assert_equal "Studio plans", @configuration.plans_title
    assert_equal "Pick a seat.", @configuration.plans_subtitle

    @configuration.merge!(plans_title: nil, plans_subtitle: "")
    assert_nil @configuration.plans_title
    assert_equal "", @configuration.plans_subtitle
  end

  def test_layout_accepts_nil_string_false_and_keyword_callable
    assert_nil @configuration.layout

    @configuration.layout = "focus"
    assert_equal "focus", @configuration.layout

    @configuration.layout = false
    assert_equal false, @configuration.layout

    callable = ->(controller:) { "focus" if controller }
    @configuration.layout = callable
    assert_equal callable, @configuration.layout
    assert_equal "focus", RecordingStudio::Layout.resolve(callable, controller: Object.new)

    @configuration.merge!(layout: nil)
    assert_nil @configuration.layout
  end

  def test_layout_rejects_invalid_values
    assert_raises(ArgumentError) { @configuration.layout = "" }
    assert_raises(ArgumentError) { @configuration.layout = :sidebar }
    assert_raises(ArgumentError) { @configuration.layout = ->(controller) { controller && "focus" } }
    assert_raises(ArgumentError) { @configuration.layout = Object.new }
    assert_nil @configuration.layout
  end

  def test_controllers_delegate_layout_and_do_not_hardcode_it
    root = File.expand_path("..", __dir__)
    stripe = File.read(File.join(root, "app/controllers/recording_studio_stripe/application_controller.rb"))
    admin = File.read(File.join(root, "app/controllers/recording_studio_stripe/admin/base_controller.rb"))
    catalogue = File.read(File.join(root, "lib/recording_studio_stripe/admin/catalogue_access.rb"))

    assert_includes stripe, "recording_studio_layout { RecordingStudioStripe.configuration.layout }"
    assert_includes admin, "recording_studio_layout { RecordingStudioStripe.configuration.layout }"
    assert_includes admin, "CatalogueAccess.allowed?"
    assert_includes admin, "CatalogueAccess.role_for(request)"
    assert_includes catalogue, "return false unless RecordingStudioStripe.accessible_loaded?"
    assert_includes catalogue, "return :view if request.get? || request.head?"
    refute_includes admin, "role: :edit"
    refute_includes admin, "return true unless defined?(RecordingStudioAccessible)"
    refute_includes catalogue, "return true unless defined?(RecordingStudioAccessible)"
    refute_includes stripe, "UsesDefaultLayout"
    refute_includes admin, "UsesDefaultLayout"
    assert_empty RecordingStudio::Layout.hardcoded_layout_paths(root)
    assert_empty RecordingStudio::Layout.hardcoded_layout_paths(File.join(root, "test/dummy"))
  end

  def test_configured_helpers_need_a_key_and_a_webhook_secret
    @configuration.secret_key = nil
    @configuration.client = nil
    @configuration.webhook_secret = nil
    @configuration.publishable_key = "pk_test_not_enough"

    refute @configuration.stripe_configured?
    refute @configuration.webhook_configured?
    refute @configuration.configured?
    assert_equal %w[STRIPE_WEBHOOK_SECRET STRIPE_SECRET_KEY], @configuration.missing_secrets
    refute @configuration.to_h.fetch(:configured)
    refute_includes @configuration.to_h.values, "pk_test_not_enough"

    @configuration.client = Object.new
    assert @configuration.stripe_configured?
    assert_equal ["STRIPE_WEBHOOK_SECRET"], @configuration.missing_secrets
    refute @configuration.configured?

    @configuration.webhook_secret = "whsec_test_fixture"
    assert @configuration.webhook_configured?
    assert @configuration.configured?
    assert_empty @configuration.missing_secrets
    assert @configuration.to_h.fetch(:configured)
    assert_equal "[set]", @configuration.to_h.fetch(:webhook_secret)
  end

  def test_module_helpers_follow_configuration
    configuration = RecordingStudioStripe.configuration
    previous_key = configuration.secret_key
    previous_client = configuration.client
    previous_secret = configuration.webhook_secret
    configuration.secret_key = "sk_test_fixture"
    configuration.client = nil
    configuration.webhook_secret = "whsec_test_fixture"

    assert RecordingStudioStripe.configured?
    assert RecordingStudioStripe.webhook_configured?

    configuration.webhook_secret = nil
    refute RecordingStudioStripe.webhook_configured?
    refute RecordingStudioStripe.configured?
  ensure
    configuration.secret_key = previous_key
    configuration.client = previous_client
    configuration.webhook_secret = previous_secret
  end

  def test_require_secrets_defaults_off_and_env_turns_it_on
    previous = ENV.fetch("RECORDING_STUDIO_STRIPE_REQUIRE_SECRETS", nil)
    ENV.delete("RECORDING_STUDIO_STRIPE_REQUIRE_SECRETS")
    refute RecordingStudioStripe::Configuration.new.require_secrets

    ENV["RECORDING_STUDIO_STRIPE_REQUIRE_SECRETS"] = "1"
    assert RecordingStudioStripe::Configuration.new.require_secrets

    ENV["RECORDING_STUDIO_STRIPE_REQUIRE_SECRETS"] = "true"
    refute RecordingStudioStripe::Configuration.new.require_secrets
  ensure
    if previous.nil?
      ENV.delete("RECORDING_STUDIO_STRIPE_REQUIRE_SECRETS")
    else
      ENV["RECORDING_STUDIO_STRIPE_REQUIRE_SECRETS"] = previous
    end
  end

  def test_client_current_raises_missing_stripe_key
    configuration = RecordingStudioStripe.configuration
    previous_key = configuration.secret_key
    previous_client = configuration.client
    configuration.secret_key = nil
    configuration.client = nil

    error = assert_raises(RecordingStudioStripe::MissingStripeKey) do
      RecordingStudioStripe::Client.current
    end

    assert_kind_of RecordingStudioStripe::NotConfigured, error
    assert_includes error.message, "STRIPE_SECRET_KEY"
  ensure
    configuration.secret_key = previous_key
    configuration.client = previous_client
  end

  def test_local_mode_is_development_or_test_without_a_stripe_key
    previous = ENV.fetch("STRIPE_SECRET_KEY", nil)
    ENV.delete("STRIPE_SECRET_KEY")
    configuration = RecordingStudioStripe::Configuration.new

    %w[development test].each do |name|
      Rails.stub(:env, ActiveSupport::StringInquirer.new(name)) do
        assert_predicate configuration, :local_mode?
      end
    end

    Rails.stub(:env, ActiveSupport::StringInquirer.new("production")) do
      refute_predicate configuration, :local_mode?
      refute configuration.stripe_configured?
    end

    configuration.secret_key = "sk_test_fixture"
    Rails.stub(:env, ActiveSupport::StringInquirer.new("development")) do
      refute_predicate configuration, :local_mode?
    end
  ensure
    if previous.nil?
      ENV.delete("STRIPE_SECRET_KEY")
    else
      ENV["STRIPE_SECRET_KEY"] = previous
    end
  end
end
