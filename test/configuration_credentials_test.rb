# frozen_string_literal: true

require "test_helper"
require "active_support/encrypted_configuration"

class ConfigurationCredentialsTest < Minitest::Test
  ENV_NAMES = %w[STRIPE_SECRET_KEY STRIPE_PUBLISHABLE_KEY STRIPE_WEBHOOK_SECRET].freeze
  CREDENTIALS_READ_ERRORS = [
    ActiveSupport::MessageEncryptor::InvalidMessage,
    ActiveSupport::EncryptedFile::MissingKeyError,
    ActiveSupport::EncryptedFile::MissingContentError,
    ActiveSupport::EncryptedFile::InvalidKeyLengthError,
    ActiveSupport::EncryptedConfiguration::InvalidKeyError,
    ActiveSupport::EncryptedConfiguration::InvalidContentError,
    Psych::SyntaxError
  ].freeze

  def setup
    @previous_env = ENV_NAMES.to_h { |name| [name, ENV.fetch(name, nil)] }
    ENV_NAMES.each { |name| ENV.delete(name) }
  end

  def teardown
    @previous_env.each do |name, value|
      if value.nil?
        ENV.delete(name)
      else
        ENV[name] = value
      end
    end
  end

  def test_env_wins_over_rails_credentials_when_both_are_set
    ENV["STRIPE_SECRET_KEY"] = "sk_test_from_env"
    ENV["STRIPE_PUBLISHABLE_KEY"] = "pk_test_from_env"
    ENV["STRIPE_WEBHOOK_SECRET"] = "whsec_test_from_env"

    with_stripe_credentials(
      secret_key: "sk_test_from_credentials",
      publishable_key: "pk_test_from_credentials",
      webhook_secret: "whsec_test_from_credentials"
    ) do
      configuration = RecordingStudioStripe::Configuration.new

      assert_equal "sk_test_from_env", configuration.secret_key
      assert_equal "pk_test_from_env", configuration.publishable_key
      assert_equal "whsec_test_from_env", configuration.webhook_secret
    end
  end

  def test_blank_and_whitespace_env_values_fall_back_to_rails_credentials
    ["", "   ", "\t"].each do |blank|
      ENV["STRIPE_SECRET_KEY"] = blank
      ENV["STRIPE_PUBLISHABLE_KEY"] = blank
      ENV["STRIPE_WEBHOOK_SECRET"] = blank

      with_stripe_credentials(
        secret_key: "sk_test_from_credentials",
        publishable_key: "pk_test_from_credentials",
        webhook_secret: "whsec_test_from_credentials"
      ) do
        configuration = RecordingStudioStripe::Configuration.new

        assert_equal "sk_test_from_credentials", configuration.secret_key
        assert_equal "pk_test_from_credentials", configuration.publishable_key
        assert_equal "whsec_test_from_credentials", configuration.webhook_secret
      end
    end
  end

  def test_unset_env_falls_back_to_rails_credentials
    with_stripe_credentials(
      secret_key: "sk_test_from_credentials",
      publishable_key: "pk_test_from_credentials",
      webhook_secret: "whsec_test_from_credentials"
    ) do
      configuration = RecordingStudioStripe::Configuration.new

      assert_equal "sk_test_from_credentials", configuration.secret_key
      assert_equal "pk_test_from_credentials", configuration.publishable_key
      assert_equal "whsec_test_from_credentials", configuration.webhook_secret
    end
  end

  def test_missing_credentials_return_nil_without_raising
    with_stripe_credentials({}) do
      configuration = RecordingStudioStripe::Configuration.new

      assert_nil configuration.secret_key
      assert_nil configuration.publishable_key
      assert_nil configuration.webhook_secret
    end
  end

  def test_undecryptable_credentials_return_nil_without_raising
    CREDENTIALS_READ_ERRORS.each do |error_class|
      with_raising_credentials(error_class) do
        configuration = RecordingStudioStripe::Configuration.new

        assert_nil configuration.secret_key
        assert_nil configuration.publishable_key
        assert_nil configuration.webhook_secret
      end
    end
  end

  def test_missing_rails_application_returns_nil_without_raising
    Rails.stub(:application, nil) do
      configuration = RecordingStudioStripe::Configuration.new

      assert_nil configuration.secret_key
      assert_nil configuration.publishable_key
      assert_nil configuration.webhook_secret
    end
  end

  def test_explicit_assignment_still_overrides_resolved_keys
    ENV["STRIPE_SECRET_KEY"] = "sk_test_from_env"
    configuration = RecordingStudioStripe::Configuration.new
    configuration.secret_key = "sk_test_assigned"
    configuration.publishable_key = "pk_test_assigned"
    configuration.webhook_secret = "whsec_test_assigned"

    assert_equal "sk_test_assigned", configuration.secret_key
    assert_equal "pk_test_assigned", configuration.publishable_key
    assert_equal "whsec_test_assigned", configuration.webhook_secret
  end

  def test_rescued_credentials_exception_classes_exist
    CREDENTIALS_READ_ERRORS.each do |error_class|
      assert error_class < Exception
    end

    source = File.read(File.expand_path("../lib/recording_studio_stripe/configuration.rb", __dir__))
    CREDENTIALS_READ_ERRORS.each do |error_class|
      assert_includes source, error_class.name
    end
    refute_includes source, "rescue StandardError"
    refute_match(/^\s*rescue\s*$/, source)
    refute_match(/rescue\s*=>/, source)
  end

  private

  def with_stripe_credentials(values, &)
    credentials = Object.new
    credentials.define_singleton_method(:dig) do |namespace, name|
      values[name] if namespace == :stripe
    end
    application = Object.new
    application.define_singleton_method(:credentials) { credentials }

    Rails.stub(:application, application, &)
  end

  def with_raising_credentials(error_class, &)
    error = build_credentials_error(error_class)
    credentials = Object.new
    credentials.define_singleton_method(:dig) do |*_keys|
      raise error
    end
    application = Object.new
    application.define_singleton_method(:credentials) { credentials }

    Rails.stub(:application, application, &)
  end

  def build_credentials_error(error_class)
    case error_class.name
    when "ActiveSupport::EncryptedFile::MissingKeyError"
      error_class.new(key_path: "config/master.key", env_key: "RAILS_MASTER_KEY")
    when "ActiveSupport::EncryptedFile::MissingContentError",
         "ActiveSupport::EncryptedConfiguration::InvalidContentError"
      error_class.new("config/credentials.yml.enc")
    when "ActiveSupport::EncryptedConfiguration::InvalidKeyError"
      error_class.new("config/credentials.yml.enc", 1)
    when "Psych::SyntaxError"
      Psych::SyntaxError.new("credentials.yml", 1, 1, 0, "could not parse", "mapping values are not allowed")
    else
      error_class.new
    end
  end
end
