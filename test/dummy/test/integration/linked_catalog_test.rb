# frozen_string_literal: true

require "test_helper"
require "devise/test/integration_helpers"

class LinkedCatalogTest < ActionDispatch::IntegrationTest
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
    @admin_root = AdminRoot.find_or_create_by!(name: "Studio Admin")
    @admin_recording = RecordingStudio.create_root_recording!(@admin_root, actor: root_actor)
    grant_owner_access!(recording: @admin_recording, actor: @user)
    sign_in @user
  end

  test "local mode still creates a product and shows public plans" do
    switch_to_root!(@admin_recording)
    get "/admin/screens/products"

    assert_response :success
    assert_includes response.body, "New Product"
    refute_includes response.body, "Link Stripe Product"

    get "/admin/screens/products/table"

    assert_response :success
    assert_includes response.body, "Public"
    assert_includes response.body, "Pack"
    assert_includes response.body, "Add Price"
    refute_includes response.body, "Sync from Stripe"

    get "#{mount}/admin/products/new"

    assert_response :success
    assert_includes response.body, "New plan"
    assert_includes response.body, "Show on plans page"
    assert_includes response.body, "Plan or extra pack"
    assert_select "select[name=kind]"
    assert_select "button", text: "Create"
    refute_includes response.body, "catalog-kind"
  end

  test "linking imports prices, writes metadata, and refuses a second link" do
    switch_to_root!(@admin_recording)
    client = use_stripe_client
    remote = client.v1.products.create(name: "Remote Pro", description: "From Stripe", metadata: { "keep" => "yes" })
    client.v1.prices.create(
      product: remote.id,
      unit_amount: 2_900,
      currency: "usd",
      recurring: { interval: "month" },
      metadata: { "included_credits" => "1000" }
    )
    other = client.v1.products.create(name: "Other Remote", metadata: {})
    client.v1.prices.create(
      product: other.id,
      unit_amount: 900,
      currency: "usd",
      recurring: { interval: "month" }
    )

    get "/admin/screens/products"

    assert_includes response.body, "Link Stripe Product"
    refute_includes response.body, "Add Price"

    get "/admin/screens/products/table"

    assert_includes response.body, "Sync from Stripe"
    refute_includes response.body, "Add Price"

    get "#{mount}/admin/products/new"

    assert_response :success
    assert_includes response.body, "Link a Stripe product"
    assert_includes response.body, "Remote Pro — Plan (1 price)"
    assert_includes response.body, "Other Remote — Plan (1 price)"
    assert_select "form[method=get]"
    assert_select "button", text: "Continue"
    refute_includes response.body, "Show on plans page"
    refute_includes response.body, "$29/month"
    refute_includes response.body, "Plan or extra pack"
    assert_select "select[name=kind]", count: 0

    assert_difference -> { RecordingStudioStripe::Product.count }, 1 do
      post "#{mount}/admin/products", params: link_params(remote.id)
    end

    product = RecordingStudioStripe::Product.find_by!(stripe_id: remote.id)
    assert_equal "Remote Pro", product.name
    assert_equal "plan", product.kind
    assert_equal "studio", product.subscription_type
    refute product.listed?
    assert_equal 4, product.limit_quantity("press_kits")
    assert_equal "Remote team", product.card_title
    assert_equal "Remote team", product.display_title
    assert_equal "For the remote team", product.card_subtitle
    assert_equal %w[generate_image], product.paywalls.pluck(:name)
    assert_equal 14, product.trial.days
    price = product.monthly_price
    assert_equal 2_900, price.unit_amount
    assert_equal 1_000, product.included_quantity("credits")
    assert_equal "month", product.reset_period("credits")

    stored = client.v1.products.retrieve(remote.id)
    metadata = stored.metadata.to_h.stringify_keys
    assert_equal "yes", metadata["keep"]
    assert_equal "plan", metadata["kind"]
    assert_equal "studio", metadata["subscription_type"]
    assert_equal "4", metadata["limit_press_kits"]
    assert_equal "14", metadata["trial_days"]
    refute metadata.key?("plan_card")

    get "#{mount}/admin/products/new"

    assert_includes response.body, "Other Remote — Plan (1 price)"
    refute_includes response.body, "Remote Pro — Plan"

    assert_no_difference -> { RecordingStudioStripe::Product.count } do
      post "#{mount}/admin/products", params: link_params(remote.id)
    end

    assert_response :unprocessable_entity
    assert_includes response.body, "That Stripe product is already linked."
    assert_includes response.body, "Remote Pro"
    assert_select "input[type=hidden][name=stripe_id][value=?]", remote.id
    assert_raises(RecordingStudioStripe::AlreadyLinked) do
      RecordingStudioStripe::LinkProduct.call(stripe_id: remote.id, kind: "plan", subscription_type: "studio")
    end

    indexes = RecordingStudioStripe::Product.connection.indexes(:recording_studio_stripe_products)
    assert indexes.any? { |index| index.unique && index.columns == ["stripe_id"] }
  end

  test "kind is inferred from stripe prices when the link omits it" do
    switch_to_root!(@admin_recording)
    client = use_stripe_client

    recurring = client.v1.products.create(name: "Recurring", metadata: { "kind" => "allowance" })
    client.v1.prices.create(product: recurring.id, unit_amount: 2_900, currency: "usd", recurring: { interval: "month" })

    with_fee = client.v1.products.create(name: "With Fee", metadata: {})
    client.v1.prices.create(product: with_fee.id, unit_amount: 2_900, currency: "usd", recurring: { interval: "month" })
    client.v1.prices.create(product: with_fee.id, unit_amount: 100, currency: "usd", metadata: { "kind" => "trial_fee" })

    pack = client.v1.products.create(name: "Token Pack", metadata: { "kind" => "plan" })
    client.v1.prices.create(product: pack.id, unit_amount: 1_000, currency: "usd")

    stored_pack = client.v1.products.create(name: "Stored Pack", metadata: { "kind" => "allowance" })
    blank = client.v1.products.create(name: "Blank", metadata: { "kind" => "nope" })
    chosen = client.v1.products.create(name: "Chosen Pack", metadata: {})
    client.v1.prices.create(product: chosen.id, unit_amount: 2_900, currency: "usd", recurring: { interval: "month" })

    get "#{mount}/admin/products/new"

    assert_includes response.body, "Token Pack — Extra pack (1 price)"
    assert_includes response.body, "Recurring — Plan (1 price)"
    assert_includes response.body, "With Fee — Plan (2 prices)"
    assert_includes response.body, "Stored Pack — Extra pack (0 prices)"
    assert_includes response.body, "Blank — Plan (0 prices)"
    refute_includes response.body, "$29/month"
    refute_includes response.body, "$10"

    assert_equal "plan", linked_kind(recurring.id)
    assert_equal "plan", linked_kind(with_fee.id)
    assert_equal "allowance", linked_kind(pack.id)
    assert_equal "allowance", linked_kind(stored_pack.id)
    assert_equal "plan", linked_kind(blank.id)
    assert_equal "allowance", linked_kind(chosen.id, kind: "allowance")
  end

  test "link form steps through the product then the plan fields" do
    switch_to_root!(@admin_recording)
    client = use_stripe_client
    plan = client.v1.products.create(name: "Remote Pro", description: "From Stripe", metadata: {})
    client.v1.prices.create(product: plan.id, unit_amount: 2_900, currency: "usd", recurring: { interval: "month" })
    client.v1.prices.create(product: plan.id, unit_amount: 100, currency: "usd")
    pack = client.v1.products.create(name: "Token Pack", metadata: {})
    client.v1.prices.create(product: pack.id, unit_amount: 1_000, currency: "usd")
    archived = client.v1.products.create(name: "Old Pro", active: false, metadata: {})

    get "#{mount}/admin/products/new", params: { stripe_id: plan.id }

    assert_response :success
    assert_select "h1", text: "Configure Remote Pro"
    assert_includes response.body, "Choose how this Stripe plan works in your app."
    assert_includes response.body, "From Stripe"
    assert_includes response.body, "Plan"
    assert_includes response.body, "$29/month"
    assert_includes response.body, "$1 one-time"
    assert_includes response.body, "Change"
    assert_includes response.body, "Show on plans page"
    assert_includes response.body, "What they get"
    assert_includes response.body, "Display title"
    assert_includes response.body, "Optional. Leave blank to use the Stripe product name."
    assert_select "input[name='plan_card[title]'][placeholder='Remote Pro']"
    refute_includes response.body, "This plan"
    assert_select "h2", text: "Remote Pro", count: 0
    assert_select "input[type=hidden][name=stripe_id][value=?]", plan.id
    assert_select "a[href=?]", "#{mount}/admin/products/new"
    assert_select "select[name=stripe_id]", count: 0
    assert_select "button", text: "Link"

    get "#{mount}/admin/products/new", params: { stripe_id: pack.id }

    assert_response :success
    assert_select "h1", text: "Confirm Token Pack"
    assert_includes response.body, "Review the Stripe details below and link this extra pack."
    assert_includes response.body, "Extra pack"
    assert_includes response.body, "$10 one-time"
    assert_includes response.body, "Change"
    refute_includes response.body, "This plan"
    refute_includes response.body, "Display title"
    refute_includes response.body, "Show on plans page"
    refute_includes response.body, "What they get"
    refute_includes response.body, "Subtitle"
    assert_select "button", text: "Link"

    get "#{mount}/admin/products/new", params: { stripe_id: "prod_missing" }

    assert_redirected_to "#{mount}/admin/products/new"
    follow_redirect!
    assert_includes response.body, "That Stripe product was not found."
    assert_select "select[name=stripe_id]"

    get "#{mount}/admin/products/new", params: { stripe_id: archived.id }

    assert_redirected_to "#{mount}/admin/products/new"

    RecordingStudioStripe::LinkProduct.call(stripe_id: plan.id, subscription_type: "studio")
    get "#{mount}/admin/products/new", params: { stripe_id: plan.id }

    assert_redirected_to "#{mount}/admin/products/new"
    follow_redirect!
    assert_includes response.body, "That Stripe product is already linked."

    later = client.v1.products.create(name: "Later Pro", metadata: {})
    client.v1.prices.create(product: later.id, unit_amount: 2_900, currency: "usd", recurring: { interval: "month" })
    post "#{mount}/admin/products", params: { stripe_id: later.id, subscription_type: "nope" }

    assert_response :unprocessable_entity
    assert_includes response.body, "Unknown plan group"
    assert_select "h1", text: "Configure Later Pro"
    assert_includes response.body, "Show on plans page"
    assert_select "input[type=hidden][name=stripe_id][value=?]", later.id
  end

  test "sync refreshes stripe fields and keeps local settings" do
    switch_to_root!(@admin_recording)
    client = use_stripe_client
    remote = client.v1.products.create(name: "Remote Pro", metadata: { "keep" => "yes", "kind" => "plan", "subscription_type" => "studio" })
    stripe_price = client.v1.prices.create(
      product: remote.id,
      unit_amount: 2_900,
      currency: "usd",
      recurring: { interval: "month" },
      metadata: { "included_credits" => "1000" }
    )
    post "#{mount}/admin/products", params: link_params(remote.id, listed: "1")
    product = RecordingStudioStripe::Product.find_by!(stripe_id: remote.id)
    product.assign_plan_card("title" => "Remote team", "subtitle" => "Stay local")
    product.save!

    client.v1.products.update(remote.id, name: "Remote Pro Plus", metadata: { "keep" => "yes", "kind" => "plan", "subscription_type" => "studio" })
    stripe_price.unit_amount = 4_500
    client.v1.prices.create(
      product: remote.id,
      unit_amount: 29_000,
      currency: "usd",
      recurring: { interval: "year" },
      metadata: { "included_credits" => "12000" }
    )

    post "#{mount}/admin/products/#{product.id}/sync"

    assert_redirected_to %r{/admin/screens/products}
    product.reload
    assert_equal "Remote Pro Plus", product.name
    assert_equal "Remote team", product.display_title
    assert product.listed?
    assert_equal "Stay local", product.card_subtitle
    assert_equal %w[generate_image], product.paywalls.pluck(:name)
    assert_equal 4_500, product.monthly_price.unit_amount
    assert_equal 1_000, product.included_quantity("credits")
    assert_equal "month", product.reset_period("credits")
  end

  test "catalogue writes need admin when stripe is connected" do
    switch_to_root!(@admin_recording)
    client = use_stripe_client
    remote = client.v1.products.create(name: "Remote Pro", metadata: {})
    sign_in_with_role(:edit)

    get "/admin/screens/products"

    assert_response :success
    refute_includes response.body, "Link Stripe Product"
    refute_includes response.body, "Sync from Stripe"

    get "#{mount}/admin/products/new"

    assert_response :success
    assert_select "form[action*='admin/products'] button[type=submit]", count: 0

    assert_no_difference -> { RecordingStudioStripe::Product.count } do
      post "#{mount}/admin/products", params: link_params(remote.id)
    end
    assert_response :forbidden
    assert_equal "Staff only.", response.body

    product = RecordingStudioStripe::Product.find_by!(name: "Pro")
    post "#{mount}/admin/products/#{product.id}/sync"

    assert_response :forbidden
    assert_equal "Staff only.", response.body
  end

  test "public hidden and retired plans" do
    switch_to_root!(@root)
    quartz = RecordingStudioStripe::Product.create!(
      stripe_id: "prod_quartz_#{SecureRandom.hex(4)}",
      name: "Quartz Plan",
      kind: "plan",
      active: true,
      listed: true,
      subscription_type: "studio",
      metadata: { "included_credits" => "500", "reset_credits" => "month" }
    )
    price = RecordingStudioStripe::Price.create!(
      stripe_id: "price_quartz_#{SecureRandom.hex(4)}",
      product: quartz,
      unit_amount: 4_200,
      currency: "usd",
      interval: "month",
      active: true,
      metadata: {}
    )
    quartz.assign_paywalls(%w[generate_image])
    quartz.assign_limits("press_kits" => 8)
    quartz.assign_plan_card("title" => "Quartz Public")
    quartz.save!
    assert_equal "Quartz Public", quartz.display_title

    get "/plans"

    assert_response :success
    assert_includes response.body, "Quartz Public"
    refute_includes response.body, "Quartz Plan"

    quartz.assign_plan_card("title" => " ")
    quartz.save!
    assert_equal "Quartz Plan", quartz.reload.display_title

    get "/plans"

    assert_response :success
    assert_includes response.body, "Quartz Plan"

    quartz.update!(listed: false)
    get "/plans"

    assert_response :success
    refute_includes response.body, "Quartz Plan"

    post recording_studio_stripe.checkout_path, params: { price_id: price.id }

    assert_equal price.id, @workspace.billing.line(:studio).subscription.price_id
    assert @workspace.billing.unlocked?(:generate_image)
    assert_equal 8, @workspace.billing.limit(:press_kits).included

    RecordingStudioStripe::Subscription.where(root_recording_id: @root.id).delete_all
    starter = RecordingStudioStripe::Product.find_by!(name: "Starter").monthly_price
    RecordingStudioStripe::ApplySubscription.call(root_recording: @root, price: starter, email: @user.email)
    patch recording_studio_stripe.subscription_path, params: { price_id: price.id }

    assert_equal price.id, @workspace.billing.line(:studio).subscription.reload.price_id

    quartz.update!(active: false)
    RecordingStudioStripe::Subscription.where(root_recording_id: @root.id).delete_all
    get "/plans"

    refute_includes response.body, "Quartz Plan"

    post recording_studio_stripe.checkout_path, params: { price_id: price.id }

    assert_redirected_to %r{/plans}
    assert_nil @workspace.billing.line(:studio).subscription

    RecordingStudioStripe::ApplySubscription.call(root_recording: @root, price: starter, email: @user.email)
    patch recording_studio_stripe.subscription_path, params: { price_id: price.id }

    assert_equal starter.id, @workspace.billing.line(:studio).subscription.reload.price_id
  end

  test "a subscriber on a retired plan keeps access and can leave" do
    switch_to_root!(@root)
    pro = RecordingStudioStripe::Product.find_by!(name: "Pro")
    price = pro.monthly_price
    pro.update!(metadata: pro.metadata.merge("included_credits" => "1000", "reset_credits" => "month"))
    RecordingStudioStripe::ApplySubscription.call(root_recording: @root, price: price, email: @user.email)
    pro.update!(active: false)

    billing = @workspace.billing
    assert billing.unlocked?(:generate_image)
    assert_equal 10, billing.limit(:press_kits).included
    assert_equal 1_000, billing.line(:studio).meter(:credits).included
    assert_equal Rational(29, 10), RecordingStudioStripe::CreditRates.rate_for(price)
    refute_includes RecordingStudioStripe::CreditRates.rows.map(&:product_name), "Pro"
    refute_includes RecordingStudioStripe::Catalog.plan_products.map(&:name), "Pro"

    get "/plans"

    refute_includes response.body, "For the usual week"

    post "#{mount}/subscription/cancel", params: { subscription_type: "studio" }

    assert @workspace.billing.line(:studio).subscription.reload.cancel_at_period_end?

    post "#{mount}/subscription/resume", params: { subscription_type: "studio" }

    refute @workspace.billing.line(:studio).subscription.reload.cancel_at_period_end?
    assert billing.unlocked?(:generate_image)

    team = RecordingStudioStripe::Product.find_by!(name: "Team").monthly_price
    patch recording_studio_stripe.subscription_path, params: { price_id: team.id }

    assert_equal team.id, @workspace.billing.line(:studio).subscription.reload.price_id

    patch recording_studio_stripe.subscription_path, params: { price_id: price.id }

    assert_equal team.id, @workspace.billing.line(:studio).subscription.reload.price_id
  end

  test "upgrade lists active plans that were already in the catalogue" do
    plan = RecordingStudioStripe::Product.create!(
      stripe_id: "prod_backfill_#{SecureRandom.hex(4)}",
      name: "Backfill Plan",
      kind: "plan",
      active: true,
      listed: false,
      subscription_type: "studio"
    )
    retired = RecordingStudioStripe::Product.create!(
      stripe_id: "prod_backfill_off_#{SecureRandom.hex(4)}",
      name: "Backfill Retired",
      kind: "plan",
      active: false,
      listed: false,
      subscription_type: "studio"
    )
    pack = RecordingStudioStripe::Product.find_by!(name: "AI token packs")
    pack.update!(listed: false)

    RecordingStudioStripe::Product.connection.execute(<<~SQL.squish)
      UPDATE recording_studio_stripe_products
      SET listed = TRUE
      WHERE kind = 'plan' AND active = TRUE
    SQL

    assert plan.reload.listed?
    refute retired.reload.listed?
    refute pack.reload.listed?
    source = File.read(Rails.root.join("../../db/migrate/20261218120000_add_listed_to_recording_studio_stripe_products.rb"))
    assert_includes source, "kind = 'plan' AND active = TRUE"
  end

  test "repeating a product webhook does not insert or drop local settings" do
    product = RecordingStudioStripe::Product.create!(
      stripe_id: "prod_replay",
      name: "Replay",
      kind: "plan",
      active: true,
      listed: false,
      subscription_type: "studio",
      metadata: { "plan_card" => { "title" => "Replay public", "subtitle" => "Keep me" }, "kind" => "plan", "subscription_type" => "studio" }
    )
    product.assign_paywalls(%w[generate_image])
    payload = {
      id: "evt_replay_prod",
      type: "product.updated",
      created: 1_700_000_000,
      data: {
        object: {
          id: "prod_replay",
          name: "Replay renamed",
          active: true,
          metadata: { kind: "plan", subscription_type: "studio" }
        }
      }
    }

    post "/webhooks/stripe", params: payload, as: :json
    post "/webhooks/stripe", params: payload, as: :json

    assert_response :success
    assert_equal 1, RecordingStudioStripe::Product.where(stripe_id: "prod_replay").count
    product.reload
    assert_equal "Replay renamed", product.name
    assert_equal "Replay public", product.display_title
    refute product.listed?
    assert_equal "Keep me", product.card_subtitle
    assert_equal %w[generate_image], product.paywalls.pluck(:name)
    assert_equal 1, RecordingStudioStripe::WebhookEvent.where(stripe_id: "evt_replay_prod").count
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

  def linked_kind(stripe_id, kind: nil)
    product = RecordingStudioStripe::LinkProduct.call(
      stripe_id: stripe_id,
      kind: kind,
      subscription_type: "studio"
    )
    product.kind
  end

  def link_params(stripe_id, listed: nil, kind: nil)
    params = {
      stripe_id: stripe_id,
      subscription_type: "studio",
      paywall_names: %w[generate_image],
      limits: { press_kits: 4 },
      trial_days: "14",
      trial_unit_amount: "100",
      plan_card: { title: "  Remote team  ", subtitle: "For the remote team" },
      included: { credits: "1000" },
      reset: { credits: "month" }
    }
    params[:listed] = listed if listed
    params[:kind] = kind if kind
    params
  end

  def sign_in_with_role(role)
    user = User.create!(
      email: "catalogue-#{role}-#{SecureRandom.hex(4)}@example.com",
      password: "Password",
      password_confirmation: "Password"
    )
    grant_owner_access!(recording: @admin_recording, actor: user, role: role)
    sign_out @user
    sign_in user
    switch_to_root!(@admin_recording)
    user
  end
end
