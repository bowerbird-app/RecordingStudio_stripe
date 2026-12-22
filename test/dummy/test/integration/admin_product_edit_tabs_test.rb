# frozen_string_literal: true

require "test_helper"
require "devise/test/integration_helpers"

class AdminProductEditTabsTest < ActionDispatch::IntegrationTest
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

  test "plan edit keeps four tabs inside one save form" do
    product = RecordingStudioStripe::Product.find_by!(name: "Starter")
    get "#{mount}/admin/products/#{product.id}/edit"

    assert_response :success
    assert_select "[data-controller='flat-pack--tabs']"
    assert_select "[role=tab]", text: "Name"
    assert_select "[role=tab]", text: "Features"
    assert_select "[role=tab]", text: "Trial"
    assert_select "[role=tab]", text: "Display"
    assert_select "[role=tab]", count: 4

    assert_select "form[action=?][method=post]", "#{mount}/admin/products/#{product.id}" do
      assert_select "input[name=_method][value=patch]"
      assert_select "input[name=name]"
      assert_select "select[name=subscription_type]"
      assert_select "input[name=description]"
      assert_select "input[name=listed]"
      assert_select "input[name='paywall_names[]']"
      assert_select "input[name='limits[press_kits]']"
      assert_select "input[name='included[ai_tokens]']"
      assert_select "input[name=trial_days]"
      assert_select "input[name=trial_unit_amount]"
      assert_select "input[name='plan_card[title]']"
      assert_select "input[name='plan_card[subtitle]']"
      assert_select "button[type=submit]", text: "Save"
    end

    refute_includes response.body, "Sync from Stripe"
    refute_includes response.body, "Paid trial"
    assert_includes response.body, "Trial days"
    refute_includes response.body, "Pricing card"
    refute_select "[data-controller='flat-pack--collapse']"
    assert_includes response.body, "Hide on the card"
    assert_includes response.body, "Custom lines"
    refute_includes response.body, "Plans page"
    assert_select "turbo-frame#plan-card-preview"
    assert_select "[data-controller='recording-studio-stripe--plan-card-preview']"
    assert_select "turbo-frame#plan-card-preview button[disabled]", text: "Choose plan"
  end

  test "saving a plan writes fields from every tab in one request" do
    product = RecordingStudioStripe::Product.find_by!(name: "Starter")

    patch "#{mount}/admin/products/#{product.id}", params: {
      name: "Starter",
      subscription_type: "studio",
      description: "A quieter start.",
      listed: "1",
      paywall_names: %w[export_csv],
      limits: { press_kits: 6 },
      included: { ai_tokens: "1500", api_calls: "20000" },
      reset: { ai_tokens: "month", api_calls: "month" },
      trial_days: "7",
      trial_unit_amount: "50",
      plan_card: {
        title: "Quiet start",
        subtitle: "For a small desk"
      }
    }

    assert_redirected_to "/admin/screens/products"
    product.reload
    assert_equal "Starter", product.name
    assert_equal "A quieter start.", product.description
    assert product.listed?
    assert_equal %w[export_csv], product.paywalls.order(:name).pluck(:name)
    assert_equal 6, product.limit_quantity("press_kits")
    assert_equal 1_500, product.included_quantity("ai_tokens")
    assert_equal 7, product.trial.days
    assert_equal 50, product.trial.unit_amount
    assert_equal "Quiet start", product.card_title
    assert_equal "For a small desk", product.card_subtitle
  end

  test "saving the card lines writes hide, order, and custom text" do
    product = RecordingStudioStripe::Product.find_by!(name: "Starter")

    patch "#{mount}/admin/products/#{product.id}", params: {
      name: "Starter",
      included: { ai_tokens: "1000000", api_calls: "10000" },
      reset: { ai_tokens: "month", api_calls: "month" },
      plan_card: {
        hide: [ "meter:api_calls" ],
        order: %w[meter:ai_tokens limit:press_kits meter:api_calls],
        labels: {
          "limit:press_kits" => "  Room for three press kits  ",
          "meter:ai_tokens" => "",
          "meter:api_calls" => ""
        }
      }
    }

    assert_redirected_to "/admin/screens/products"
    settings = product.reload.plan_card_settings
    assert_equal [ "meter:api_calls" ], settings["hide"]
    assert_equal %w[meter:ai_tokens limit:press_kits meter:api_calls], settings["order"]
    assert_equal({ "limit:press_kits" => "Room for three press kits" }, settings["labels"])
    lines = RecordingStudioStripe::PlanFeatures.for(product, product.monthly_price).map(&:text)
    assert_equal [ "1m ai tokens", "Room for three press kits" ], lines.first(2)
    refute_includes lines, "3 press kits"
    refute(lines.any? { |text| text.include?("api calls") })
  end

  test "clearing every custom text drops labels from the card" do
    product = RecordingStudioStripe::Product.find_by!(name: "Starter")
    product.assign_plan_card(product.plan_card_settings.merge("labels" => { "limit:press_kits" => "Old text" }))
    product.save!

    patch "#{mount}/admin/products/#{product.id}", params: {
      name: "Starter",
      plan_card: { order: %w[limit:press_kits], labels: { "limit:press_kits" => "" } }
    }

    assert_redirected_to "/admin/screens/products"
    refute product.reload.plan_card_settings.key?("labels")
    assert_includes RecordingStudioStripe::PlanFeatures.for(product, product.monthly_price).map(&:text), "3 press kits"
  end

  test "pack edit keeps the short form without tabs" do
    pack = RecordingStudioStripe::Product.find_by!(name: "AI token packs")
    get "#{mount}/admin/products/#{pack.id}/edit"

    assert_response :success
    assert_includes response.body, "This pack does not open features."
    assert_select "[role=tab]", count: 0
    assert_select "[data-controller='flat-pack--tabs']", count: 0
    assert_select "input[name=name]"
    assert_select "input[name=description]"
    assert_select "input[name=listed]"
    refute_select "input[name='plan_card[title]']"
    refute_select "input[name=trial_days]"
    refute_select "turbo-frame#plan-card-preview"
    assert_select "button[type=submit]", text: "Save"
  end

  test "sync from Stripe sits in the page nav as a POST" do
    use_stripe_client
    product = RecordingStudioStripe::Product.find_by!(name: "Pro")
    get "#{mount}/admin/products/#{product.id}/edit"

    assert_response :success
    assert_includes response.body, "Sync from Stripe"
    assert_select "form[action=?][method=post]", "#{mount}/admin/products/#{product.id}/sync" do
      assert_select "button[type=submit]", text: "Sync from Stripe"
    end
    assert_select "form[action=?]", "#{mount}/admin/products/#{product.id}" do
      refute_select "button", text: "Sync from Stripe"
    end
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

  def teardown
    RecordingStudioStripe.configuration.client = @previous_client if instance_variable_defined?(:@previous_client)
    super
  end
end
