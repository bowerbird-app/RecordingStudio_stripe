# frozen_string_literal: true

require "test_helper"
require "devise/test/integration_helpers"

class AdminPlanCardPreviewTest < ActionDispatch::IntegrationTest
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
    @starter = RecordingStudioStripe::Product.find_by!(name: "Starter")
  end

  test "preview renders unsaved display fields without saving the product" do
    original_title = @starter.card_title
    original_subtitle = @starter.card_subtitle
    original_hide = @starter.plan_card_settings["hide"]
    original_order = @starter.plan_card_settings["order"]
    original_extras = @starter.plan_card_settings["extras"]
    original_name = @starter.name
    original_limits = @starter.limit_quantity("press_kits")
    original_trial_days = @starter.trial.days

    post "#{mount}/admin/products/#{@starter.id}/preview", params: {
      name: "Starter",
      paywall_names: [],
      limits: { press_kits: 6 },
      included: { ai_tokens: "1500", api_calls: "20000" },
      reset: { ai_tokens: "month", api_calls: "month" },
      trial_days: "7",
      trial_unit_amount: "0",
      plan_card: {
        title: "Quiet start",
        subtitle: "A desk for one",
        hide: ["meter:api_calls"],
        order: "meter:ai_tokens\nlimit:press_kits",
        extras: {
          "0" => { text: "We'll call you back today", icon: "phone" }
        }
      }
    }

    assert_response :success
    assert_select "turbo-frame#plan-card-preview"
    assert_includes response.body, "Quiet start"
    assert_includes response.body, "A desk for one"
    assert_includes response.body, "call you back today"
    refute_includes response.body, "api calls"
    assert_includes response.body, "1k ai tokens"
    assert_match(/1k ai tokens.*6 press kits/m, response.body)
    assert_select "button[disabled]", text: "Try now"
    refute_select "form[action=?]", "/billing/checkout"

    @starter.reload
    assert_equal original_name, @starter.name
    assert_equal original_title, @starter.card_title
    assert_equal original_subtitle, @starter.card_subtitle
    assert_equal original_hide, @starter.plan_card_settings["hide"]
    assert_equal original_order, @starter.plan_card_settings["order"]
    assert_equal original_extras, @starter.plan_card_settings["extras"]
    assert_equal original_limits, @starter.limit_quantity("press_kits")
    assert_equal original_trial_days, @starter.trial.days
  end

  test "preview applies unsaved line order, hide, and custom text without saving" do
    original_card = @starter.plan_card_settings

    post "#{mount}/admin/products/#{@starter.id}/preview", params: {
      name: "Starter",
      plan_card: {
        hide: [ "meter:api_calls" ],
        order: %w[meter:ai_tokens limit:press_kits meter:api_calls],
        labels: {
          "limit:press_kits" => "Room for three press kits",
          "meter:ai_tokens" => "",
          "meter:api_calls" => "Never shown"
        }
      }
    }

    assert_response :success
    assert_match(/ai tokens.*Room for three press kits/m, response.body)
    refute_includes response.body, "3 press kits"
    refute_includes response.body, "Never shown"
    refute_includes response.body, "api calls"
    assert_equal original_card, @starter.reload.plan_card_settings
  end

  test "preview uses the product name when display title is blank" do
    post "#{mount}/admin/products/#{@starter.id}/preview", params: {
      name: "Starter desk",
      plan_card: { title: "", subtitle: "For a quiet start" }
    }

    assert_response :success
    assert_includes response.body, "Starter desk"
    assert_includes response.body, "For a quiet start"
    assert_equal "Starter", @starter.reload.name
  end

  test "pack preview is not found" do
    pack = RecordingStudioStripe::Product.find_by!(name: "AI token packs")

    post "#{mount}/admin/products/#{pack.id}/preview", params: { name: pack.name }

    assert_response :not_found
  end

  private

  def mount
    RecordingStudioStripe.configuration.mount_path
  end
end
