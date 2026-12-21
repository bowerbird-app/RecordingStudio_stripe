# frozen_string_literal: true

require "test_helper"
require "devise/test/integration_helpers"

class LimitUnitsAdminTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    RecordingStudioStripe::SeedDemoCatalog.call
    @user = User.find_or_create_by!(email: "admin@admin.com") do |user|
      user.password = "Password"
      user.password_confirmation = "Password"
    end
    @admin_root = AdminRoot.find_or_create_by!(name: "Studio Admin")
    @admin_recording = RecordingStudio.create_root_recording!(@admin_root, actor: root_actor)
    grant_owner_access!(recording: @admin_recording, actor: @user)
    sign_in @user
    switch_to_root!(@admin_recording)
  end

  teardown do
    RecordingStudioStripe.configuration.client = @previous_client if instance_variable_defined?(:@previous_client)
  end

  test "meter unit comes from configuration and is not stored" do
    meter = RecordingStudioStripe::Meter.find_by!(name: "ai_tokens")

    assert_equal "tokens", meter.unit
    assert_nil RecordingStudioStripe::Meter.find_by!(name: "api_calls").unit
    refute meter.attributes.key?("unit")
  end

  test "new product form shows the byte picker and the custom unit label" do
    get "#{mount}/admin/products/new"

    assert_response :success
    assert_includes response.body, "Max file size"
    assert_includes response.body, "Recording time (minutes)"
    assert_includes response.body, "Type the size, then pick B, KB, MB, or GB."
    assert_select "input[name='limits[max_file_bytes]'][placeholder='50']"
    refute_select "input[name='limits[max_file_bytes]'][placeholder='3']"
    assert_select "select[name='limit_units[max_file_bytes]'] option[value='B']"
    assert_select "select[name='limit_units[max_file_bytes]'] option[value='KB']"
    assert_select "select[name='limit_units[max_file_bytes]'] option[value='MB'][selected]"
    assert_select "select[name='limit_units[max_file_bytes]'] option[value='GB']"
    assert_select "input[name='limits[recording_minutes]']"
    refute_select "input[name='limits[recording_minutes]'][placeholder='3']"
    refute_select "select[name='limit_units[recording_minutes]']"
  end

  test "creating a product converts the byte picker and still accepts a raw integer" do
    assert_difference -> { RecordingStudioStripe::Product.count }, 1 do
      post "#{mount}/admin/products", params: {
        name: "Picker Plan",
        kind: "plan",
        subscription_type: "studio",
        limits: { press_kits: "3", max_file_bytes: "50", recording_minutes: "120" },
        limit_units: { max_file_bytes: "MB" }
      }
    end

    picker = RecordingStudioStripe::Product.find_by!(name: "Picker Plan")
    assert_equal 50.megabytes, picker.limit_quantity("max_file_bytes")
    assert_equal 120, picker.limit_quantity("recording_minutes")

    assert_difference -> { RecordingStudioStripe::Product.count }, 1 do
      post "#{mount}/admin/products", params: {
        name: "Raw Plan",
        kind: "plan",
        subscription_type: "studio",
        limits: { press_kits: "3", max_file_bytes: 2.gigabytes }
      }
    end

    raw = RecordingStudioStripe::Product.find_by!(name: "Raw Plan")
    assert_equal 2.gigabytes, raw.limit_quantity("max_file_bytes")
  end

  test "editing a product preselects the cleanest byte unit and saves a new size" do
    product = RecordingStudioStripe::Product.find_by!(name: "Starter")
    product.assign_limits("max_file_bytes" => 1500, "recording_minutes" => 45)
    product.save!

    get "#{mount}/admin/products/#{product.id}/edit"

    assert_response :success
    assert_select "input[name='limits[max_file_bytes]'][value='1500']"
    assert_select "select[name='limit_units[max_file_bytes]'] option[value='B'][selected]"
    assert_select "input[name='limits[recording_minutes]'][value='45']"
    assert_includes response.body, "Recording time (minutes)"

    patch "#{mount}/admin/products/#{product.id}", params: {
      name: product.name,
      subscription_type: "studio",
      limits: { press_kits: "3", max_file_bytes: "2", recording_minutes: "90" },
      limit_units: { max_file_bytes: "GB" }
    }

    assert_redirected_to "/admin/screens/products"
    product.reload
    assert_equal 2.gigabytes, product.limit_quantity("max_file_bytes")
    assert_equal 90, product.limit_quantity("recording_minutes")

    get "#{mount}/admin/products/#{product.id}/edit"

    assert_select "input[name='limits[max_file_bytes]'][value='2']"
    assert_select "select[name='limit_units[max_file_bytes]'] option[value='GB'][selected]"
  ensure
    RecordingStudioStripe::SeedDemoCatalog.call
  end

  test "linking a stripe product converts the byte picker" do
    client = use_stripe_client
    remote = client.v1.products.create(name: "Linked Size", metadata: {})
    client.v1.prices.create(
      product: remote.id,
      unit_amount: 1900,
      currency: "usd",
      recurring: { interval: "month" }
    )

    get "#{mount}/admin/products/new", params: { stripe_id: remote.id }

    assert_response :success
    assert_select "select[name='limit_units[max_file_bytes]']"
    assert_includes response.body, "Recording time (minutes)"

    assert_difference -> { RecordingStudioStripe::Product.count }, 1 do
      post "#{mount}/admin/products", params: {
        stripe_id: remote.id,
        subscription_type: "studio",
        limits: { press_kits: "4", max_file_bytes: "3", recording_minutes: "30" },
        limit_units: { max_file_bytes: "KB" }
      }
    end

    product = RecordingStudioStripe::Product.find_by!(stripe_id: remote.id)
    assert_equal 3.kilobytes, product.limit_quantity("max_file_bytes")
    assert_equal 30, product.limit_quantity("recording_minutes")
    stored = client.v1.products.retrieve(remote.id)
    assert_equal 3.kilobytes.to_s, stored.metadata.to_h.stringify_keys["limit_max_file_bytes"]
  end

  test "complimentary plan form converts bytes and shows meter units" do
    get "#{mount}/admin/complimentary_plans/new"

    assert_response :success
    assert_select "select[name='limit_units[max_file_bytes]']"
    assert_includes response.body, "Recording time (minutes)"
    assert_includes response.body, "Included ai tokens each month (tokens)"
    assert_includes response.body, "Included api calls each month"
    refute_includes response.body, "Included api calls each month ("

    assert_difference -> { RecordingStudioStripe::Product.where(complimentary: true).count }, 1 do
      post "#{mount}/admin/complimentary_plans", params: {
        name: "Byte friends",
        subscription_type: "studio",
        limits: { press_kits: "2", max_file_bytes: "1", recording_minutes: "15" },
        limit_units: { max_file_bytes: "GB" },
        included: { ai_tokens: "100", api_calls: "10", credits: "5" }
      }
    end

    product = RecordingStudioStripe::Product.find_by!(name: "Byte friends")
    assert_equal 1.gigabyte, product.limit_quantity("max_file_bytes")
    assert_equal 15, product.limit_quantity("recording_minutes")

    get "#{mount}/admin/complimentary_plans/#{product.id}/edit"

    assert_response :success
    assert_select "input[name='limits[max_file_bytes]'][value='1']"
    assert_select "select[name='limit_units[max_file_bytes]'] option[value='GB'][selected]"
    assert_includes response.body, "Included ai tokens each month (tokens)"

    patch "#{mount}/admin/complimentary_plans/#{product.id}", params: {
      name: product.name,
      subscription_type: "studio",
      limits: { press_kits: "2", max_file_bytes: "512", recording_minutes: "15" },
      limit_units: { max_file_bytes: "MB" },
      included: { ai_tokens: "100", api_calls: "10", credits: "5" }
    }

    assert_equal 512.megabytes, product.reload.limit_quantity("max_file_bytes")
  end

  test "price forms show a configured meter unit" do
    product = RecordingStudioStripe::Product.find_by!(name: "Starter")
    price = product.monthly_price

    get "#{mount}/admin/prices/new", params: { product_id: product.id }

    assert_response :success
    assert_includes response.body, "Included ai tokens (tokens)"
    assert_includes response.body, "Included api calls"
    refute_includes response.body, "Included api calls ("

    get "#{mount}/admin/prices/#{price.id}/edit"

    assert_response :success
    assert_includes response.body, "Included ai tokens (tokens)"
    assert_includes response.body, "Included api calls"
  end

  private

  def mount
    RecordingStudioStripe.configuration.mount_path
  end

  def use_stripe_client
    @previous_client = RecordingStudioStripe.configuration.client
    client = RecordingStudioStripe::Testing::Client.new
    RecordingStudioStripe.configuration.client = client
    client
  end
end
