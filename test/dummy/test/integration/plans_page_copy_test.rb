# frozen_string_literal: true

require "test_helper"
require "devise/test/integration_helpers"

class PlansPageCopyTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    RecordingStudioStripe::SeedDemoCatalog.call
    @user = User.find_or_create_by!(email: "admin@admin.com") do |user|
      user.password = "Password"
      user.password_confirmation = "Password"
    end
    @workspace = Workspace.find_or_create_by!(name: "Studio Workspace")
    @root = RecordingStudio.create_root_recording!(@workspace, actor: root_actor)
    grant_owner_access!(recording: @root, actor: @user)
    sign_in @user
    switch_to_root!(@root)
  end

  test "plans page uses the locale title and the two-interval subtitle" do
    get "/plans"

    assert_response :success
    assert_select "[data-plans-heading] h1", text: "Pricing"
    assert_select "[data-plans-heading] p", text: "Monthly or yearly. You can switch later."
    assert_select "[data-fp-style='primary'].fp-pill-button-slots", minimum: 1
    assert_select "a", text: "Monthly"
    assert_select "a", text: "Yearly"
  end

  test "a monthly-only catalog hides the interval pills and uses the interval-neutral subtitle" do
    RecordingStudioStripe::Price.where(interval: "year").update_all(active: false)

    get "/plans"

    assert_response :success
    assert_select "[data-plans-heading] h1", text: "Pricing"
    assert_select "[data-plans-heading] p", text: "Pick a plan. You can switch later."
    refute_includes response.body, "Monthly or yearly. You can switch later."
    assert_select "[data-fp-style='primary'].fp-pill-button-slots", count: 0
    assert_select "a", text: "Monthly", count: 0
    assert_select "a", text: "Yearly", count: 0
    assert_select "[data-plan-group='studio'] h3", text: "Pro"
    assert_select "[data-plan-group='studio'] p", text: "$29/mo$1trial"
    assert_select "[data-plan-group='inbox'] h3", text: "Inbox"
  end

  test "host plans title and subtitle replace the locale copy" do
    with_plans_copy(title: "Studio plans", subtitle: "Pick a seat that fits.") do
      get "/plans"

      assert_response :success
      assert_select "[data-plans-heading] h1", text: "Studio plans"
      assert_select "[data-plans-heading] p", text: "Pick a seat that fits."
      refute_includes response.body, ">Pricing<"
      refute_includes response.body, "Monthly or yearly. You can switch later."
    end
  end

  test "a blank host plans subtitle is left off the heading" do
    with_plans_copy(title: "Studio plans", subtitle: "") do
      get "/plans"

      assert_response :success
      assert_select "[data-plans-heading] h1", text: "Studio plans"
      assert_nil css_select("[data-plans-heading] p").first
    end
  end

  test "a host subtitle stays put on a monthly-only catalog" do
    RecordingStudioStripe::Price.where(interval: "year").update_all(active: false)

    with_plans_copy(subtitle: "Host copy") do
      get "/plans"

      assert_response :success
      assert_select "[data-plans-heading] p", text: "Host copy"
      refute_includes response.body, "Pick a plan. You can switch later."
      assert_select "[data-fp-style='primary'].fp-pill-button-slots", count: 0
    end
  end

  private

  def with_plans_copy(title: :keep, subtitle: :keep)
    configuration = RecordingStudioStripe.configuration
    previous_title = configuration.plans_title
    previous_subtitle = configuration.plans_subtitle
    configuration.plans_title = title unless title == :keep
    configuration.plans_subtitle = subtitle unless subtitle == :keep
    yield
  ensure
    configuration.plans_title = previous_title
    configuration.plans_subtitle = previous_subtitle
  end
end
