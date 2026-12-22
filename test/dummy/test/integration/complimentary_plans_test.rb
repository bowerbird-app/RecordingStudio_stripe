# frozen_string_literal: true

require "test_helper"
require "devise/test/integration_helpers"

class ComplimentaryPlansTest < ActionDispatch::IntegrationTest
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
    @workspace = Workspace.create!(name: "Friends #{SecureRandom.hex(4)}")
    @root = RecordingStudio.create_root_recording!(@workspace, actor: root_actor)
    grant_owner_access!(recording: @root, actor: @user)
    sign_in @user
  end

  test "creating and editing a complimentary plan never calls Stripe" do
    with_stripe_boom do
      product = RecordingStudioStripe::CreateComplimentaryPlan.call(
        name: "Friends",
        description: "For friends",
        subscription_type: "studio",
        paywall_names: ["generate_image"],
        limits: { "press_kits" => "4" },
        included: { "ai_tokens" => "2500" }
      )

      assert product.complimentary?
      assert_nil product.stripe_id
      assert_equal "plan", product.kind
      assert product.active?
      refute product.listed?
      price = product.monthly_price
      assert_nil price.stripe_id
      assert_equal 0, price.unit_amount
      assert_equal "usd", price.currency
      assert_equal "month", price.interval
      assert price.active?
      assert_equal 2500, product.included_quantity("ai_tokens")
      assert_equal "month", product.reset_period("ai_tokens")
      assert_equal 4, product.limit_quantity("press_kits")
      assert_includes product.paywalls.map(&:name), "generate_image"

      RecordingStudioStripe::UpdateComplimentaryPlan.call(
        product: product,
        name: "Closer friends",
        description: "Still free",
        subscription_type: "studio",
        paywall_names: %w[generate_image export_csv],
        limits: { "press_kits" => "6" },
        included: { "ai_tokens" => "80" }
      )
    end

    product = RecordingStudioStripe::Product.find_by!(name: "Closer friends")
    also = with_stripe_boom do
      RecordingStudioStripe::CreateComplimentaryPlan.call(name: "Also free", subscription_type: "studio")
    end
    assert_equal 80, product.included_quantity("ai_tokens")
    assert_equal 6, product.limit_quantity("press_kits")
    assert_equal %w[export_csv generate_image], product.paywalls.order(:name).pluck(:name)
    assert_nil product.stripe_id
    assert_nil also.stripe_id
    assert_equal 2, RecordingStudioStripe::Product.where(complimentary: true, stripe_id: nil).count
  end

  test "complimentary plans stay off plans and credit rates" do
    product = create_friends_plan
    product.update!(listed: true)
    product.update!(metadata: product.metadata.merge("included_credits" => "100", "reset_credits" => "month"))
    product.monthly_price.update!(unit_amount: 500)

    switch_to_root!(@root)
    get "/plans"

    assert_response :success
    refute_includes response.body, "Friends"
    pro = RecordingStudioStripe::Product.find_by!(name: "Pro")
    assert_includes response.body, recording_studio_stripe.checkout_path
    refute_includes response.body, recording_studio_stripe.subscription_change_path(price_id: pro.monthly_price.id)
    refute_includes RecordingStudioStripe::Catalog.plan_products.map(&:id), product.id
    refute_includes RecordingStudioStripe::CreditRates.rows.map(&:product_name), "Friends"
  end

  test "grant, replace, block a paid plan, and revoke" do
    product = create_friends_plan
    other = RecordingStudioStripe::CreateComplimentaryPlan.call(name: "Inner circle", subscription_type: "studio")

    granted = nil
    with_stripe_boom do
      granted = RecordingStudioStripe::GrantComplimentaryPlan.call(
        root_recording: @root,
        product: product,
        note: "Launch gift",
        actor: @user
      )
    end

    assert granted.complimentary?
    assert_nil granted.stripe_id
    assert_nil granted.customer_id
    assert_equal "active", granted.status
    assert_nil granted.current_period_end
    assert_equal "Launch gift", granted.metadata["note"]
    assert_equal product.monthly_price, granted.price

    replaced = RecordingStudioStripe::GrantComplimentaryPlan.call(root_recording: @root, product: other, actor: @user)
    assert_equal "canceled", granted.reload.status
    assert_equal "active", replaced.status
    assert_equal 1, RecordingStudioStripe::Subscription.current.where(root_recording_id: @root.id, complimentary: true).count

    revoked = with_stripe_boom do
      RecordingStudioStripe::RevokeComplimentaryPlan.call(subscription: replaced, actor: @user)
    end
    assert_equal "canceled", revoked.status
    assert_equal @user.id.to_s, revoked.metadata["revoked_by"]

    paid = RecordingStudioStripe::ApplySubscription.call(
      root_recording: @root,
      price: RecordingStudioStripe::Product.find_by!(name: "Pro").monthly_price
    )
    refute paid.complimentary?
    assert_equal "active", paid.status

    error = with_stripe_boom do
      assert_raises(RecordingStudioStripe::ComplimentaryPlan) do
        RecordingStudioStripe::GrantComplimentaryPlan.call(root_recording: @root, product: product, actor: @user)
      end
    end
    assert_equal "Cancel the paid subscription first.", error.message
    assert_equal "active", paid.reload.status
    refute paid.complimentary?
  end

  test "a complimentary plan grants paywalls limits and this month's included meters" do
    product = create_friends_plan
    RecordingStudioStripe::GrantComplimentaryPlan.call(root_recording: @root, product: product, actor: @user)
    travel_to Time.utc(2026, 12, 18, 15, 0, 0) do
      billing = @workspace.billing

      assert billing.unlocked?(:generate_image)
      refute billing.unlocked?(:export_csv)
      assert_equal 4, billing.limit(:press_kits).included
      assert billing.limit(:press_kits).available?(1)
      meter = billing.line(:studio).meter(:ai_tokens)
      assert_equal 2500, meter.included
      assert meter.available?(10)
      period = RecordingStudioStripe::UsagePeriod.for(
        root_recording: @root,
        meter: RecordingStudioStripe::Meter.fetch("ai_tokens"),
        subscription_type: "studio"
      )
      assert_equal Time.current.beginning_of_month, period.starts_at
      assert_equal Time.current.end_of_month, period.ends_at
    end
  end

  test "billing shows complimentary and hides stripe actions" do
    product = create_friends_plan
    RecordingStudioStripe::GrantComplimentaryPlan.call(root_recording: @root, product: product, actor: @user)
    switch_to_root!(@root)

    get "/billing"

    assert_response :success
    assert_includes response.body, "Friends"
    assert_includes response.body, "Complimentary"
    assert_includes response.body, "On the house. No card, and it doesn"
    assert_includes response.body, "Change plan"
    refute_includes response.body, "Manage billing on Stripe"
    assert_select "a", text: "Cancel", count: 0
  end

  test "local checkout replaces the complimentary plan with a paid one" do
    product = create_friends_plan
    granted = RecordingStudioStripe::GrantComplimentaryPlan.call(root_recording: @root, product: product, actor: @user)
    switch_to_root!(@root)
    price = RecordingStudioStripe::Product.find_by!(name: "Starter").monthly_price

    post recording_studio_stripe.checkout_path, params: { price_id: price.id }

    assert_redirected_to %r{/billing}
    assert_equal "canceled", granted.reload.status
    paid = RecordingStudioStripe::Subscription.current_for(root_recording_id: @root.id, subscription_type: "studio")
    refute paid.complimentary?
    assert_equal "active", paid.status
    assert_equal price, paid.price
  end

  test "a stubbed subscription webhook activates the paid plan and cancels complimentary" do
    product = create_friends_plan
    granted = RecordingStudioStripe::GrantComplimentaryPlan.call(root_recording: @root, product: product, actor: @user)
    price = RecordingStudioStripe::Product.find_by!(name: "Pro").monthly_price
    secret = "whsec_complimentary_upgrade"
    client = ComplimentaryReadClient.new(subscription_snapshot("sub_comp_paid", price.stripe_id))
    payload = subscription_event("evt_comp_paid", "sub_comp_paid", price).to_json

    with_webhook_settings(client: client, webhook_secret: secret) do
      post "/webhooks/stripe",
           params: payload,
           headers: {
             "CONTENT_TYPE" => "application/json",
             "HTTP_STRIPE_SIGNATURE" => signed_header(payload, secret)
           }
    end

    assert_response :success
    assert_equal "canceled", granted.reload.status
    paid = RecordingStudioStripe::Subscription.find_by!(stripe_id: "sub_comp_paid")
    assert_equal "active", paid.status
    refute paid.complimentary?
    assert_equal price, paid.price
    assert_equal 1, RecordingStudioStripe::Subscription.current.where(
      root_recording_id: @root.id,
      subscription_type: "studio"
    ).count
  end

  test "portal cancel resume and change plan do not call stripe for a complimentary subscription" do
    product = create_friends_plan
    granted = RecordingStudioStripe::GrantComplimentaryPlan.call(root_recording: @root, product: product, actor: @user)
    RecordingStudioStripe::Customer.create!(
      root_recording_id: @root.id,
      stripe_id: "cus_complimentary_local",
      email: "friends@example.com"
    )
    price = RecordingStudioStripe::Product.find_by!(name: "Pro").monthly_price

    with_stripe_boom do
      portal = assert_raises(RecordingStudioStripe::ComplimentaryPlan) do
        RecordingStudioStripe::StartPortalSession.call(root_recording: @root, return_url: "https://example.test/billing")
      end
      cancel = assert_raises(RecordingStudioStripe::ComplimentaryPlan) do
        RecordingStudioStripe::CancelSubscription.call(root_recording: @root, subscription_type: "studio")
      end
      resume = assert_raises(RecordingStudioStripe::ComplimentaryPlan) do
        RecordingStudioStripe::ResumeSubscription.call(root_recording: @root, subscription_type: "studio")
      end
      change = assert_raises(RecordingStudioStripe::ComplimentaryPlan) do
        RecordingStudioStripe::ChangePlan.call(root_recording: @root, price: price, actor: @user)
      end
      assert_equal "This plan is complimentary. There is no Stripe billing to open.", portal.message
      assert_equal "This plan is complimentary. Staff revoke it.", cancel.message
      assert_equal "This plan is complimentary. Staff revoke it.", resume.message
      assert_equal "This plan is complimentary. Choose a paid plan to check out.", change.message
    end

    assert_equal "active", granted.reload.status
  end

  test "stubbed checkout from a complimentary plan does not change the plan" do
    product = create_friends_plan
    granted = RecordingStudioStripe::GrantComplimentaryPlan.call(root_recording: @root, product: product, actor: @user)
    client = RecordingStudioStripe::Testing::Client.new
    price = RecordingStudioStripe::Product.find_by!(name: "Pro").monthly_price
    previous = RecordingStudioStripe.configuration.client
    RecordingStudioStripe.configuration.client = client

    result = RecordingStudioStripe::StartCheckout.call(
      root_recording: @root,
      price: price,
      actor: @user,
      success_url: "https://example.test/billing?checkout=ok",
      cancel_url: "https://example.test/plans"
    )

    assert_nil result[:changed]
    assert result[:session_id].present?
    assert_empty client.subscription_updates
    assert_empty client.subscription_cancels
    assert_equal "active", granted.reload.status
  ensure
    RecordingStudioStripe.configuration.client = previous
  end

  test "site admin can open every complimentary route and other roles cannot" do
    product = create_friends_plan
    granted = RecordingStudioStripe::GrantComplimentaryPlan.call(root_recording: @root, product: product, actor: @user)
    switch_to_root!(@admin_recording)

    get "/admin/screens/products"

    assert_response :success
    assert_includes response.body, "New Complimentary Plan"

    get "/admin/screens/products/table"

    assert_response :success
    assert_includes response.body, "Complimentary"
    refute_includes response.body, "/admin/prices/new?product_id=#{product.id}"

    get "/admin/screens/subscriptions"

    assert_response :success
    assert_includes response.body, "Grant Complimentary Plan"

    get "/admin/screens/subscriptions/table"

    assert_response :success
    assert_includes response.body, "Friends"
    assert_includes response.body, "Complimentary"
    assert_includes response.body, "Revoke"
    assert_includes response.body, "/admin/subscriptions/#{granted.id}/revoke"

    get "#{mount}/admin/complimentary_plans/new"

    assert_response :success
    assert_includes response.body, "New complimentary plan"
    assert_includes response.body, "Lives in this app. Stripe never sees it."
    refute_includes response.body, "This plan"
    refute_includes response.body, "What they get"

    assert_difference -> { RecordingStudioStripe::Product.where(complimentary: true).count }, 1 do
      post "#{mount}/admin/complimentary_plans", params: {
        name: "Screen plan",
        description: "From the form",
        subscription_type: "studio",
        paywall_names: ["export_csv"],
        limits: { "press_kits" => "2" },
        included: { "ai_tokens" => "15" }
      }
    end
    assert_response :redirect
    screen_plan = RecordingStudioStripe::Product.find_by!(name: "Screen plan")
    assert_nil screen_plan.stripe_id
    assert_equal 15, screen_plan.included_quantity("ai_tokens")

    get "#{mount}/admin/complimentary_plans/#{product.id}/edit"

    assert_response :success
    assert_includes response.body, "Friends"
    refute_includes response.body, "This plan"
    refute_includes response.body, "What they get"

    patch "#{mount}/admin/complimentary_plans/#{product.id}", params: {
      name: "Friends edited",
      subscription_type: "studio",
      included: { "ai_tokens" => "9" }
    }

    assert_response :redirect
    assert_equal 9, product.reload.included_quantity("ai_tokens")

    get "#{mount}/admin/complimentary_grants/new"

    assert_response :success
    assert_includes response.body, @workspace.name
    assert_includes response.body, @root.id
    assert_includes response.body, "Friends edited"

    %i[view edit].each do |role|
      sign_in_with_role(role)
      complimentary_routes(product, granted).each do |verb, path, params|
        assert_no_difference -> { RecordingStudioStripe::Product.where(complimentary: true).count } do
          public_send(verb, path, params: params)
        end
        assert_response :forbidden, "#{role} #{verb} #{path}"
        assert_equal "Staff only.", response.body
      end
    end

    assert_equal "active", granted.reload.status
    sign_in @user
    switch_to_root!(@admin_recording)
    post "#{mount}/admin/subscriptions/#{granted.id}/revoke"

    assert_response :redirect
    assert_equal "canceled", granted.reload.status

    outsider = User.create!(
      email: "outsider-#{SecureRandom.hex(4)}@example.com",
      password: "Password",
      password_confirmation: "Password"
    )
    sign_out @user
    sign_in outsider
    get "#{mount}/admin/complimentary_plans/new"

    assert_response :forbidden
  end

  private

  def mount
    RecordingStudioStripe.configuration.mount_path
  end

  def create_friends_plan
    RecordingStudioStripe::CreateComplimentaryPlan.call(
      name: "Friends",
      description: "For friends",
      subscription_type: "studio",
      paywall_names: ["generate_image"],
      limits: { "press_kits" => "4" },
      included: { "ai_tokens" => "2500" }
    )
  end

  def with_stripe_boom
    previous = RecordingStudioStripe.configuration.client
    RecordingStudioStripe.configuration.client = StripeBoom.new
    yield
  ensure
    RecordingStudioStripe.configuration.client = previous
  end

  def sign_in_with_role(role)
    user = User.create!(
      email: "comp-#{role}-#{SecureRandom.hex(4)}@example.com",
      password: "Password",
      password_confirmation: "Password"
    )
    grant_owner_access!(recording: @admin_recording, actor: user, role: role, manager_actor: @user)
    sign_out @user
    sign_in user
    switch_to_root!(@admin_recording)
  end

  def complimentary_routes(product, subscription)
    [
      [:get, "#{mount}/admin/complimentary_plans/new", {}],
      [:post, "#{mount}/admin/complimentary_plans", { name: "Denied", subscription_type: "studio" }],
      [:get, "#{mount}/admin/complimentary_plans/#{product.id}/edit", {}],
      [:patch, "#{mount}/admin/complimentary_plans/#{product.id}", { name: "Denied edit", subscription_type: "studio" }],
      [:get, "#{mount}/admin/complimentary_grants/new", {}],
      [:post, "#{mount}/admin/complimentary_grants", { product_id: product.id, root_recording_id: @root.id }],
      [:post, "#{mount}/admin/subscriptions/#{subscription.id}/revoke", {}]
    ]
  end

  def with_webhook_settings(client:, webhook_secret:)
    configuration = RecordingStudioStripe.configuration
    previous = { client: configuration.client, webhook_secret: configuration.webhook_secret }
    configuration.client = client
    configuration.webhook_secret = webhook_secret
    yield
  ensure
    configuration.client = previous[:client]
    configuration.webhook_secret = previous[:webhook_secret]
  end

  def subscription_event(id, subscription_id, price)
    {
      "id" => id,
      "object" => "event",
      "type" => "customer.subscription.created",
      "created" => 1_700_000_000,
      "data" => {
        "object" => {
          "id" => subscription_id,
          "customer" => "cus_#{subscription_id}",
          "status" => "active",
          "cancel_at_period_end" => false,
          "metadata" => { "root_recording_id" => @root.id.to_s },
          "items" => {
            "data" => [
              {
                "id" => "si_#{subscription_id}",
                "price" => { "id" => price.stripe_id },
                "current_period_start" => 1_700_000_000,
                "current_period_end" => 1_702_592_000
              }
            ]
          }
        }
      }
    }
  end

  def subscription_snapshot(id, price_id)
    Stripe::StripeObject.construct_from(
      "id" => id,
      "status" => "active",
      "customer" => "cus_#{id}",
      "cancel_at_period_end" => false,
      "metadata" => { "root_recording_id" => @root.id.to_s },
      "items" => {
        "data" => [
          {
            "id" => "si_#{id}",
            "price" => { "id" => price_id },
            "current_period_start" => 1_700_000_000,
            "current_period_end" => 1_702_592_000
          }
        ]
      }
    )
  end

  def signed_header(payload, secret)
    timestamp = Time.now
    signature = Stripe::Webhook::Signature.compute_signature(timestamp, payload, secret)
    Stripe::Webhook::Signature.generate_header(timestamp, signature)
  end
end

class StripeBoom
  def v1
    raise "Stripe was called"
  end
end

class ComplimentaryReadClient
  def initialize(subscription)
    @subscription = subscription
  end

  def v1
    self
  end

  def subscriptions
    self
  end

  def retrieve(_id)
    @subscription
  end

  def update(*)
    raise "Stripe update"
  end

  def cancel(*)
    raise "Stripe cancel"
  end
end
