# frozen_string_literal: true

require "test_helper"
require "minitest/mock"
require "devise/test/integration_helpers"

class BillingFlowTest < ActionDispatch::IntegrationTest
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

  test "plans page lists monthly Products" do
    get "/plans"

    assert_response :success
    assert_includes response.body, "Pricing"
    refute_includes response.body, "Pick a plan"
    assert_includes response.body, "Studio"
    assert_includes response.body, "Inbox"
    assert_includes response.body, "Pro"
    assert_includes response.body, "Starter"
    assert_includes response.body, "Team"
    assert_includes response.body, "Inbox Plus"
    assert_includes response.body, "Inbox Pro"
    assert_select "[data-plan-group='studio'] p", text: "$9/mo"
    assert_select "[data-plan-group='studio'] p", text: "$29/mo$1trial"
    assert_select "[data-plan-group='studio'] p", text: "$79/mo"
    assert_select "[data-plan-group='inbox'] p", text: "$25/mo"
    assert_select "[data-plan-group='inbox'] p", text: "$90/mo"
    assert_select "[data-plan-group='studio'] p", text: "For a quiet start"
    refute_includes response.body, "py-[var(--card-padding-md)]"
    assert_plan_cards_share_subgrid_rows("studio")
    assert_plan_cards_share_subgrid_rows("inbox")
    assert_select "[data-plan-group='studio'] p", text: "For the usual week"
    assert_select "[data-plan-group='studio'] p", text: "For the whole crew"
    assert_select "[data-plan-group='inbox'] p", text: "For what people send"
    assert_select "[data-plan-group='studio'] h3", count: 3
    assert_select "[data-plan-group='inbox'] h3", count: 3
    assert_equal %w[Starter Pro Team], css_select("[data-plan-group='studio'] h3").map(&:text)
    assert_equal [ "Inbox", "Inbox Plus", "Inbox Pro" ], css_select("[data-plan-group='inbox'] h3").map(&:text)
    assert_includes response.body, "10m ai tokens"
    assert_includes response.body, "3 press kits"
    assert_includes response.body, "10 press kits"
    assert_includes response.body, "25 press kits"
    assert_includes response.body, "Generate an image"
    assert_includes response.body, "Export CSV"
    assert_includes response.body, "Someone picks up the phone"
    assert_includes response.body, "M6 6.878V6a2.25"
    assert_includes response.body, "M9.813 15.904"
    assert_includes response.body, "m2.25 15.75 5.159-5.159"
    refute_includes response.body, "data-flat-pack--icon-name-value"
    assert_includes response.body, "Monthly"
    assert_includes response.body, "Yearly"
    assert_select "a", text: "Weekly", count: 0
    assert_includes response.body, "[border-radius:var(--tabs-pill-corner-radius)]"
    refute_includes response.body, "[&>*]:border-r-0"
    refute_includes response.body, "border-b border-[var(--card-border-color)]"
    refute_includes response.body, "border-t border-[var(--card-border-color)]"
    assert_select "body[data-recording-studio-default-layout='true']", count: 1
    assert_select "html[data-theme='rounded']", count: 1
    assert_select "[data-plans-align='center'][data-plan-density='auto']", count: 1
    assert_includes response.body, "What\u2019s included"
    assert_select "[data-plan-density='auto'] details summary", text: "What\u2019s included"
    assert_select "h1", text: "Pricing", count: 1
    assert_select "[data-plans-heading].text-center", count: 1
    assert_select "[data-plans-heading].text-center h1", text: "Pricing"
    assert_select "[data-plans-heading].fp-on-backdrop p", text: "Monthly or yearly. You can switch later."
    assert_backdrop_heading_leaves_cards_alone
    assert_interval_pill_track
    assert_select "[data-plan-group-heading]", count: 2
    assert_select "[data-plan-group-heading].items-center", count: 2
    refute_select "a[aria-label='Close']"
    assert_includes response.body, "items-stretch"
    assert_includes response.body, "lg:grid-cols-3"
    assert_select "form[action*='checkout'][data-turbo=false]"
    refute_includes response.body, "Unlimited vibes"
    refute_includes response.body, "Add included usage on the Price"

    pro = RecordingStudioStripe::Product.find_by!(name: "Pro")
    rows_html = ApplicationController.render(
      RecordingStudioStripe::PlanCardComponent.new(
        product: pro,
        interval: "month",
        subscription: nil,
        density: :rows
      )
    )
    panel_id = "plan-included-#{pro.id}-month-content"
    rows = Nokogiri::HTML(rows_html)
    assert_select rows, "button[aria-expanded='false'][aria-controls='#{panel_id}']",
                  text: "What\u2019s included"
    assert_select rows, "##{panel_id}[hidden]"
  end

  test "a missing Price leaves that plan off the interval" do
    starter = RecordingStudioStripe::Product.find_by!(name: "Starter")
    starter.monthly_price.update!(active: false)

    get "/plans"

    assert_response :success
    refute_includes response.body, "No month Price yet"
    refute_includes response.body, "For a quiet start"
    assert_includes response.body, "For the usual week"
    assert_equal %w[Pro Team], css_select("[data-plan-group='studio'] h3").map(&:text)

    html = ApplicationController.render(
      RecordingStudioStripe::PlanCardComponent.new(product: starter, interval: "month", subscription: nil)
    )

    assert_includes html, "No month Price yet"
    refute_includes html, "For a quiet start"
    refute_includes html, "<details"
    card = Nokogiri::HTML(html).at_css(".fp-card")
    assert_equal "cards", card["data-plan-density"]
    card_html = card.to_html
    refute_includes card_html, "Choose plan"
    refute_includes card_html, "py-[var(--card-padding-md)]"
    regions = card.element_children.first.element_children
    assert_equal 4, regions.size
    assert regions[0].at_css("h3")
    assert_includes regions[0].text, "No month Price yet"
    assert_empty regions[1].text.strip
    assert_empty regions[2].text.strip
    assert regions[3].at_css("li")
  end

  test "plans with no Prices show the empty state" do
    RecordingStudioStripe::Price.update_all(active: false)

    get "/plans"

    assert_response :success
    assert_includes response.body, "No prices yet"
    refute_includes response.body, ">Monthly<"
    refute_includes response.body, "For a quiet start"
  end

  test "public pricing page centers the plan cards" do
    sign_out @user
    get "/pricing"

    assert_response :success
    assert_includes response.body, "Pricing"
    refute_includes response.body, "Pick a plan"
    assert_includes response.body, "Studio"
    assert_includes response.body, "Inbox"
    assert_includes response.body, "Pro"
    assert_includes response.body, "Starter"
    assert_includes response.body, "Team"
    assert_includes response.body, "Inbox Plus"
    assert_includes response.body, "Inbox Pro"
    assert_select "[data-plan-group='studio'] p", text: "$29/mo$1trial"
    assert_select "[data-plan-group='studio'] p", text: "For the usual week"
    assert_select "html[data-theme='rounded']", count: 1
    assert_select "[data-plans-align='center']", count: 1
    assert_select "[data-plans-heading].text-center", count: 1
    assert_select "[data-plans-heading].fp-on-backdrop p", text: "Monthly or yearly. You can switch later."
    assert_backdrop_heading_leaves_cards_alone
    assert_interval_pill_track
    assert_select "[data-plan-group-heading]", count: 2
    assert_equal %w[Starter Pro Team], css_select("[data-plan-group='studio'] h3").map(&:text)
    assert_equal [ "Inbox", "Inbox Plus", "Inbox Pro" ], css_select("[data-plan-group='inbox'] h3").map(&:text)
    assert_includes response.body, "items-stretch"
    assert_includes response.body, "lg:grid-cols-3"
    refute_includes response.body, "data-recording-studio-default-layout"
    assert_includes response.body, "Generate an image"
    assert_includes response.body, "Export CSV"
    assert_includes response.body, "Someone picks up the phone"
    assert_includes response.body, "3 press kits"
  end

  test "catalog lists plan products cheapest first" do
    names = RecordingStudioStripe::Catalog.plan_products.map(&:name)
    studio = RecordingStudioStripe::Catalog.plan_groups.find { |group| group[:key] == "studio" }[:products].map(&:name)
    inbox = RecordingStudioStripe::Catalog.plan_groups.find { |group| group[:key] == "inbox" }[:products].map(&:name)

    assert_equal %w[Starter Pro Team], studio
    assert_equal [ "Inbox", "Inbox Plus", "Inbox Pro" ], inbox
    refute_equal names.sort, names
  end

  test "plan cards sort by price even when products arrive out of order" do
    team = RecordingStudioStripe::Product.find_by!(name: "Team")
    starter = RecordingStudioStripe::Product.find_by!(name: "Starter")
    html = ApplicationController.render(
      RecordingStudioStripe::PlansComponent.new(
        groups: [
          {
            products: [ team, starter ],
            monthly_href: "/pricing",
            yearly_href: "/pricing?interval=year"
          }
        ]
      )
    )

    titles = html.scan(%r{<h3[^>]*>([^<]+)</h3>}).flatten
    assert_equal %w[Starter Team], titles
  end

  test "plans hide the type heading when only one type has products" do
    product = RecordingStudioStripe::Product.find_by!(name: "Pro")
    html = ApplicationController.render(
      RecordingStudioStripe::PlansComponent.new(
        groups: [
          {
            key: "studio",
            label: "Studio",
            products: [ product ],
            monthly_href: "/pricing",
            yearly_href: "/pricing?interval=year"
          },
          {
            key: "inbox",
            label: "Inbox",
            products: [],
            monthly_href: "/pricing",
            yearly_href: "/pricing?interval=year"
          }
        ],
        align: :center
      )
    )

    assert_includes html, "Pro"
    assert_includes html, "Pricing"
    assert_includes html, "Monthly"
    assert_includes html, "Yearly"
    refute_includes html, ">Weekly<"
    refute_includes html, "data-plan-group-heading"
    refute_includes html, ">Studio<"
    refute_includes html, ">Inbox<"
    assert_includes html, "text-center"
    assert_includes html, "items-center"
  end

  test "public pricing page shows yearly Prices" do
    sign_out @user
    get "/pricing", params: { interval: "year" }

    assert_response :success
    assert_select "[data-plan-group='studio'] p", text: "$90/yr"
    assert_select "[data-plan-group='studio'] p", text: "$290/yr$1trial"
    assert_select "[data-plan-group='studio'] p", text: "$790/yr"
    assert_select "[data-plans-align='center']", count: 1
    assert_equal %w[Starter Pro Team], css_select("[data-plan-group='studio'] h3").map(&:text)
  end

  test "plans page shows yearly Prices on the same Products" do
    get "/plans", params: { interval: "year" }

    assert_response :success
    assert_includes response.body, "Pro"
    assert_includes response.body, "Starter"
    assert_includes response.body, "Inbox Plus"
    assert_includes response.body, "Team"
    assert_select "[data-plan-group='studio'] p", text: "$90/yr"
    assert_select "[data-plan-group='studio'] p", text: "$290/yr$1trial"
    assert_select "[data-plan-group='studio'] p", text: "$790/yr"
    assert_select "[data-plan-group='inbox'] p", text: "$250/yr"
    assert_select "[data-plan-group='inbox'] p", text: "$900/yr"
    assert_equal %w[Starter Pro Team], css_select("[data-plan-group='studio'] h3").map(&:text)
  end

  test "plans page toggles monthly and yearly per group" do
    get "/plans", params: { interval: { studio: "year" } }

    assert_response :success
    assert_select "[data-plan-group='studio'] [data-plan-group-heading]", count: 1
    assert_select "[data-plan-group='inbox'] [data-plan-group-heading]", count: 1
    assert_select "[data-plan-group-heading].items-center", count: 2
    assert_select "[data-plan-group='studio'] a", text: "Yearly"
    assert_select "[data-plan-group='inbox'] a", text: "Yearly"
    assert_select "[aria-label='Studio yearly']"
    assert_select "[aria-label='Inbox monthly']"
    assert_select "[data-plan-group='studio'] p", text: "$90/yr"
    assert_select "[data-plan-group='studio'] p", text: "$290/yr$1trial"
    assert_select "[data-plan-group='inbox'] p", text: "$25/mo"
    assert_select "[data-plan-group='inbox'] p", text: "$50/mo"
    refute_includes response.body, "$250/year"
    refute_includes response.body, "$500/year"
  end

  test "plans component rejects an unknown align" do
    error = assert_raises ArgumentError do
      RecordingStudioStripe::PlansComponent.new(
        products: [],
        interval: "month",
        monthly_href: "/plans",
        yearly_href: "/plans?interval=year",
        align: :right
      )
    end

    assert_match(/left or :center/, error.message)
  end

  test "checkout in local mode starts a subscription" do
    price = RecordingStudioStripe::Product.find_by!(name: "Pro").monthly_price

    post recording_studio_stripe.checkout_path, params: { price_id: price.id }

    assert_redirected_to %r{/billing}
    follow_redirect!
    assert_response :success
    assert_includes response.body, "Pro"
    assert_predicate @workspace.billing.subscription, :active?
    assert @workspace.billing.unlocked?(:generate_image)
    refute @workspace.billing.unlocked?(:export_csv)
    assert RecordingStudioAccessible.authorized_action?(
      actor: @user,
      action: :generate_image,
      recording: @root
    )
    refute RecordingStudioAccessible.authorized_action?(
      actor: @user,
      action: :export_csv,
      recording: @root
    )
  end

  test "upgrade takes effect immediately" do
    starter = RecordingStudioStripe::Product.find_by!(name: "Starter").monthly_price
    pro = RecordingStudioStripe::Product.find_by!(name: "Pro").monthly_price
    RecordingStudioStripe::ApplySubscription.call(root_recording: @root, price: starter)

    patch recording_studio_stripe.subscription_path, params: { price_id: pro.id }

    follow_redirect!
    assert_equal pro.id, @workspace.billing.subscription.price_id
    refute @workspace.billing.subscription.scheduled_downgrade?
  end

  test "upgrade and switch open a confirmation page first" do
    starter = RecordingStudioStripe::Product.find_by!(name: "Starter").monthly_price
    pro = RecordingStudioStripe::Product.find_by!(name: "Pro").monthly_price
    RecordingStudioStripe::ApplySubscription.call(root_recording: @root, price: starter)

    get "/plans"

    assert_response :success
    assert_select "a[href*='subscription/change'][href*='#{pro.id}']", text: "Upgrade"
    refute_includes response.body, "Switch at renewal"
    refute_select "form[action*='subscription'][method='post']"

    get recording_studio_stripe.subscription_change_path, params: { price_id: pro.id }

    assert_response :success
    assert_includes response.body, "Upgrade to Pro?"
    assert_includes response.body, "$29/month, up from $9/month. You pay the difference today."
    refute_includes response.body, "Now"
    refute_includes response.body, "Next"
    refute_includes response.body, "Starter"
    assert_includes response.body, "Never mind"
    refute_includes response.body, "Keep this plan"
    refute_select "a", text: "Cancel"
    assert_select "form[action*='subscription']"
    refute_select "a[aria-label='Close']"
    assert_select "a[href='/plans'][aria-label='Pricing']"
  end

  test "downgrade confirmation names the renewal" do
    starter = RecordingStudioStripe::Product.find_by!(name: "Starter").monthly_price
    pro = RecordingStudioStripe::Product.find_by!(name: "Pro").monthly_price
    RecordingStudioStripe::ApplySubscription.call(
      root_recording: @root,
      price: pro,
      current_period_end: Time.utc(2026, 10, 12)
    )

    get "/plans"

    assert_response :success
    assert_select "a[href*='subscription/change'][href*='#{starter.id}']", text: "Downgrade"
    refute_includes response.body, "Switch at renewal"

    get recording_studio_stripe.subscription_change_path, params: { price_id: starter.id }

    assert_response :success
    assert_includes response.body, "Downgrade to Starter?"
    assert_includes response.body, "$9/month, down from $29/month. Starts on October 12, 2026."
    refute_includes response.body, "From renewal"
    refute_includes response.body, "You keep Pro"
    refute_includes response.body, "Switch at renewal"
    assert_includes response.body, "Downgrade"
  end

  test "confirmation without a live plan sends you back to plans" do
    pro = RecordingStudioStripe::Product.find_by!(name: "Pro").monthly_price

    get recording_studio_stripe.subscription_change_path, params: { price_id: pro.id }

    assert_redirected_to %r{/plans}
  end

  test "checkout for a live type opens confirmation instead of changing immediately" do
    starter = RecordingStudioStripe::Product.find_by!(name: "Starter").monthly_price
    pro = RecordingStudioStripe::Product.find_by!(name: "Pro").monthly_price
    RecordingStudioStripe::ApplySubscription.call(root_recording: @root, price: starter)

    assert_no_difference -> { RecordingStudioStripe::Subscription.where(root_recording_id: @root.id).count } do
      post recording_studio_stripe.checkout_path, params: { price_id: pro.id }
    end

    assert_redirected_to recording_studio_stripe.subscription_change_path(price_id: pro.id)
    assert_equal starter.id, @workspace.billing.line(:studio).subscription.price_id

    follow_redirect!
    assert_includes response.body, "Upgrade to Pro?"

    patch recording_studio_stripe.subscription_path, params: { price_id: pro.id }

    follow_redirect!
    assert_equal pro.id, @workspace.billing.line(:studio).subscription.price_id
  end

  test "downgrade schedules for renewal" do
    starter = RecordingStudioStripe::Product.find_by!(name: "Starter").monthly_price
    pro = RecordingStudioStripe::Product.find_by!(name: "Pro").monthly_price
    RecordingStudioStripe::ApplySubscription.call(root_recording: @root, price: pro)

    patch recording_studio_stripe.subscription_path, params: { price_id: starter.id }

    follow_redirect!
    subscription = @workspace.billing.subscription
    assert_equal pro.id, subscription.price_id
    assert_equal starter.id, subscription.scheduled_price_id
  end

  test "billing explains the wait when checkout returns before Stripe writes" do
    get recording_studio_stripe.root_path, params: { checkout: "ok" }

    assert_response :success
    assert_includes response.body, "Stripe is confirming this plan"
    refute_includes response.body, "You're on"
  end

  test "billing has no close anchor" do
    get "/billing"

    assert_response :success
    refute_select "a[aria-label='Close']"
  end

  test "usage has no close anchor" do
    get "/billing/usage"

    assert_response :success
    refute_select "a[aria-label='Close']"
    assert_select "[data-usage='true']"
    refute_includes response.body, "Usage this period"
    refute_includes response.body, "Studio usage"
    assert_includes response.body, "AI tokens"
    assert_includes response.body, "API calls"
  end

  test "change plan reads the Stripe item id when metadata is missing" do
    previous_client = RecordingStudioStripe.configuration.client
    client = RecordingStudioStripe::Testing::Client.new
    RecordingStudioStripe.configuration.client = client
    starter = RecordingStudioStripe::Product.find_by!(name: "Starter").monthly_price
    pro = RecordingStudioStripe::Product.find_by!(name: "Pro").monthly_price
    subscription = RecordingStudioStripe::ApplySubscription.call(
      root_recording: @root,
      price: starter,
      stripe_subscription_id: "sub_item_lookup"
    )
    subscription.update!(metadata: {})

    RecordingStudioStripe::ChangePlan.call(root_recording: @root, price: pro)

    assert_equal starter.id, @workspace.billing.subscription.reload.price_id
    assert_equal "si_item_lookup", @workspace.billing.subscription.metadata["stripe_item_id"]
  ensure
    RecordingStudioStripe.configuration.client = previous_client
  end

  test "downgrade creates a schedule then updates phases" do
    previous_client = RecordingStudioStripe.configuration.client
    client = RecordingStudioStripe::Testing::Client.new
    RecordingStudioStripe.configuration.client = client
    starter = RecordingStudioStripe::Product.find_by!(name: "Starter").monthly_price
    pro = RecordingStudioStripe::Product.find_by!(name: "Pro").monthly_price
    RecordingStudioStripe::ApplySubscription.call(
      root_recording: @root,
      price: pro,
      stripe_subscription_id: "sub_down"
    )

    RecordingStudioStripe::ChangePlan.call(root_recording: @root, price: starter)

    assert_equal [{ from_subscription: "sub_down" }], client.schedule_creates
    phases = client.schedule_updates.first[:phases]
    assert_equal 2, phases.size
    assert_equal starter.stripe_id, phases.last[:items].first[:price]
    assert_equal starter.id, @workspace.billing.subscription.reload.scheduled_price_id
    assert_equal pro.id, @workspace.billing.subscription.price_id
  ensure
    RecordingStudioStripe.configuration.client = previous_client
  end

  test "allowance checkout uses a new idempotency key each time" do
    previous_client = RecordingStudioStripe.configuration.client
    client = RecordingStudioStripe::Testing::Client.new
    RecordingStudioStripe.configuration.client = client
    pack = RecordingStudioStripe::Price.one_time.find_by!("metadata ->> 'allowance' = '5000000'")

    2.times do
      RecordingStudioStripe::StartCheckout.call(
        root_recording: @root,
        price: pack,
        actor: @user,
        success_url: "http://www.example.com/billing?checkout=ok",
        cancel_url: "http://www.example.com/plans"
      )
    end

    keys = client.checkout_idempotency_keys
    assert_equal 2, keys.uniq.size
    keys.each { |key| assert_match(/\Acheckout-.+-#{Regexp.escape(pack.stripe_id)}-/, key) }
  ensure
    RecordingStudioStripe.configuration.client = previous_client
  end

  test "cancel stays active until period end" do
    pro = RecordingStudioStripe::Product.find_by!(name: "Pro").monthly_price
    RecordingStudioStripe::ApplySubscription.call(root_recording: @root, price: pro)

    post recording_studio_stripe.subscription_cancel_path

    follow_redirect!
    assert_predicate @workspace.billing.subscription, :canceling?
    assert_predicate @workspace.billing.subscription, :active?
  end

  test "meter remaining is included plus purchased minus usage" do
    pro = RecordingStudioStripe::Product.find_by!(name: "Pro").monthly_price
    pack = RecordingStudioStripe::Price.one_time.find_by!("metadata ->> 'allowance' = '5000000'")
    RecordingStudioStripe::ApplySubscription.call(root_recording: @root, price: pro)
    RecordingStudioStripe::ApplyAllowance.call(root_recording: @root, price: pack)

    meter = @workspace.billing.meter(:ai_tokens)
    meter.record(1_000_000)

    assert_equal 10_000_000, meter.included
    assert_equal 5_000_000, meter.purchased
    assert_equal 1_000_000, meter.usage
    assert_equal 14_000_000, meter.remaining
    assert meter.available?(14_000_000)
    refute meter.available?(14_000_001)

    meter.spend(1)
    assert_equal 1_000_001, meter.usage
    meter.spend(100, idempotency_key: "tok-retry")
    meter.spend(100, idempotency_key: "tok-retry")
    assert_equal 1_000_101, @workspace.billing.meter(:ai_tokens).usage
    error = assert_raises(RecordingStudioStripe::MeterLimitReached) { meter.spend(14_000_000) }
    assert_includes error.user_message, "ai tokens"
    meter.record(14_000_000)
    assert_equal 15_000_101, @workspace.billing.meter(:ai_tokens).usage
  end

  test "usage page shows used of the cap" do
    pro = RecordingStudioStripe::Product.find_by!(name: "Pro").monthly_price
    RecordingStudioStripe::ApplySubscription.call(root_recording: @root, price: pro)

    get recording_studio_stripe.usage_path

    assert_response :success
    refute_includes response.body, "Studio usage"
    refute_includes response.body, "Inbox usage"
    assert_includes response.body, "AI tokens"
    assert_includes response.body, "0 of 10000000"
    assert_includes response.body, "0 of 10"
    refute_includes response.body, "Need a bit more"
    refute_includes response.body, "+5m ai tokens"
    refute_includes response.body, "Add this pack"
    refute_includes response.body, "10m left"
    refute_includes response.body, "Included 10m"
    refute_includes response.body, "0/10"
    refute_includes response.body, "on this plan."
    assert_includes response.body, "grid-cols-1"
    refute_includes response.body, "md:grid-cols-2"
    refute_includes response.body, "Manage billing on Stripe"
    refute_includes response.body, "Current plan"
    refute_includes response.body, "Breakdown"
  end

  test "usage card offers breakdown when extra packs add to the plan" do
    pro = RecordingStudioStripe::Product.find_by!(name: "Pro").monthly_price
    pack = RecordingStudioStripe::Price.one_time.find_by!("metadata ->> 'allowance' = '5000000'")
    RecordingStudioStripe::ApplySubscription.call(root_recording: @root, price: pro)
    RecordingStudioStripe::ApplyAllowance.call(root_recording: @root, price: pack)

    get recording_studio_stripe.usage_path

    assert_response :success
    assert_includes response.body, "10m on this plan. 5m from extra packs."
    assert_includes response.body, "0 of 15000000"
    refute_includes response.body, "Breakdown"
    refute_includes response.body, "Total this period"
    refute_includes response.body, "15m"
    refute_includes response.body, "Studio usage"
  end

  test "billing page omits meters until usage is recorded" do
    pro = RecordingStudioStripe::Product.find_by!(name: "Pro").monthly_price
    RecordingStudioStripe::ApplySubscription.call(root_recording: @root, price: pro)

    get recording_studio_stripe.root_path

    assert_response :success
    refute_includes response.body, "See usage"
    refute_includes response.body, "Studio usage"
    refute_includes response.body, "0%"
    assert_includes response.body, ">Active</"
    refute_includes response.body, ">Current</"
    assert_includes response.body, "badge-success-background-color"
    refute_includes response.body, "badge-primary-background-color"
    refute_includes response.body, "badge-info-background-color"
    assert_select "h3", text: "Pro"
    assert_select ".fp-card"
    assert_includes response.body, "fp-type-body--xs"
    assert_includes response.body, "justify-between"
    active_at = response.body.index(">Active</")
    name_at = response.body.index(">Pro</")

    assert active_at
    assert name_at
    assert_operator name_at, :<, active_at
    assert_includes response.body, "md:grid-cols-2"
  end

  test "billing shows see usage after a cap is used" do
    pro = RecordingStudioStripe::Product.find_by!(name: "Pro").monthly_price
    RecordingStudioStripe::ApplySubscription.call(root_recording: @root, price: pro)
    @root.record(PressKit) { |kit| kit.name = "Launch kit" }

    get recording_studio_stripe.root_path

    assert_response :success
    assert_includes response.body, "See usage"
    assert_includes response.body, recording_studio_stripe.usage_path
    refute_includes response.body, "Studio usage"
    refute_includes response.body, "Launch kit"
  end

  test "billing shows see usage after a meter is spent" do
    pro = RecordingStudioStripe::Product.find_by!(name: "Pro").monthly_price
    RecordingStudioStripe::ApplySubscription.call(root_recording: @root, price: pro)
    @workspace.billing.line(:studio).meter(:ai_tokens).record(1)

    get recording_studio_stripe.root_path

    assert_response :success
    assert_includes response.body, "See usage"
    assert_includes response.body, recording_studio_stripe.usage_path
  end

  test "buying an extra pack increases remaining" do
    pro = RecordingStudioStripe::Product.find_by!(name: "Pro").monthly_price
    pack = RecordingStudioStripe::Price.one_time.find_by!("metadata ->> 'allowance' = '5000000'")
    RecordingStudioStripe::ApplySubscription.call(root_recording: @root, price: pro)

    post recording_studio_stripe.allowances_path, params: { price_id: pack.id }

    follow_redirect!
    assert_equal 15_000_000, @workspace.billing.meter(:ai_tokens).remaining
  end

  test "billing hides manage billing before a customer exists" do
    get recording_studio_stripe.root_path

    assert_response :success
    refute_includes response.body, "Manage billing on Stripe"
    refute_includes response.body, 'data-fp-style="stripe"'
    refute_includes response.body, "See usage"
    assert_includes response.body, "Nothing to charge yet."
    assert_includes response.body, "Pick a plan when you’re ready."
    refute_includes response.body, "Usage still counts if you record it"
    refute_includes response.body, "Need a bit more"
    refute_includes response.body, "Add this pack"
    refute_includes response.body, "Unlimited vibes"
  end

  test "manage billing hides when Accessible is undefined even with a customer" do
    RecordingStudioStripe::EnsureCustomer.call(root_recording: @root, email: @user.email)

    RecordingStudioStripe.stub(:accessible_loaded?, false) do
      get recording_studio_stripe.root_path
    end

    assert_response :success
    refute_includes response.body, "Manage billing on Stripe"
  end

  test "manage billing shows when a customer exists without an active plan" do
    RecordingStudioStripe::EnsureCustomer.call(root_recording: @root, email: @user.email)

    get recording_studio_stripe.root_path

    assert_response :success
    assert_includes response.body, "No plan yet"
    assert_includes response.body, "Manage billing on Stripe"
    assert_includes response.body, "recording_studio_stripe/button"
    refute_includes response.body, "See usage"
    assert_select '[data-fp-style="stripe"]', text: /Manage billing on Stripe/
    assert_select '[data-fp-style="primary"]', text: /See pricing/
  end

  test "boot registers the stripe Flatpack button style" do
    assert_includes FlatPack::Button.styles, :stripe
    assert_equal :raised, FlatPack::Button::StyleRegistry.press_for(:stripe)
  end

  test "stripe button stylesheet is served" do
    css_path = ActionController::Base.helpers.stylesheet_path("recording_studio_stripe/button")

    get css_path

    assert_response :success
    assert_includes response.body, "#635bff"
    assert_includes response.body, "#0a2540"
    assert_includes response.body, 'data-fp-style="stripe"'
  end

  test "manage billing shows after checkout and stays local without keys" do
    price = RecordingStudioStripe::Product.find_by!(name: "Pro").monthly_price

    post recording_studio_stripe.checkout_path, params: { price_id: price.id }
    follow_redirect!

    assert_response :success
    assert_includes response.body, "Manage billing on Stripe"
    assert_includes response.body, "M2.25 8.25h19.5"
    refute_includes response.body, "data-flat-pack--icon-name-value"
    assert_includes response.body, 'data-fp-style="stripe"'
    assert_includes response.body, "recording_studio_stripe/button"
    assert_includes response.body, recording_studio_stripe.portal_path

    post recording_studio_stripe.portal_path

    assert_redirected_to %r{/billing}
    follow_redirect!
    assert_includes response.body, "Invoices and cards live in Stripe. Add keys to open them."
  end

  test "ensure customer updates email" do
    customer = RecordingStudioStripe::EnsureCustomer.call(root_recording: @root, email: "first@example.com")
    RecordingStudioStripe::EnsureCustomer.call(root_recording: @root, email: "next@example.com")

    assert_equal "next@example.com", customer.reload.email
  end

  test "product update merges Stripe metadata" do
    previous_client = RecordingStudioStripe.configuration.client
    client = RecordingStudioStripe::Testing::Client.new
    RecordingStudioStripe.configuration.client = client
    product = RecordingStudioStripe::Product.find_by!(name: "Starter")
    client.v1.products.update(product.stripe_id, metadata: { "tax_code" => "txcd_1", "kind" => "plan" })

    RecordingStudioStripe::UpdateProduct.call(
      product: product,
      name: product.name,
      description: product.description,
      paywall_names: product.paywalls.map(&:name),
      limits: { "press_kits" => 3 }
    )

    stored = client.v1.products.retrieve(product.stripe_id)
    assert_equal "txcd_1", stored.metadata["tax_code"]
    assert_equal "3", stored.metadata["limit_press_kits"]

    RecordingStudioStripe::UpdateProduct.call(
      product: product.reload,
      name: product.name,
      description: product.description,
      paywall_names: product.paywalls.map(&:name),
      limits: { "press_kits" => "" }
    )

    stored = client.v1.products.retrieve(product.stripe_id)
    assert_equal "txcd_1", stored.metadata["tax_code"]
    assert_equal "", stored.metadata["limit_press_kits"]
    refute stored.metadata.key?("plan_card")
  ensure
    RecordingStudioStripe.configuration.client = previous_client
  end

  test "plan card extras stay local when Stripe metadata is merged" do
    previous_client = RecordingStudioStripe.configuration.client
    client = RecordingStudioStripe::Testing::Client.new
    RecordingStudioStripe.configuration.client = client
    product = RecordingStudioStripe::Product.find_by!(name: "Starter")
    client.v1.products.update(product.stripe_id, metadata: { "kind" => "plan" })

    RecordingStudioStripe::UpdateProduct.call(
      product: product,
      name: product.name,
      description: product.description,
      paywall_names: product.paywalls.map(&:name),
      limits: { "press_kits" => 3 },
      plan_card: {
        "subtitle" => "For a quiet start",
        "hide" => [ "meter:api_calls" ],
        "extras" => [ { "key" => "priority", "text" => "Someone picks up the phone", "icon" => "phone" } ]
      }
    )

    stored = client.v1.products.retrieve(product.stripe_id)
    refute stored.metadata.key?("plan_card")
    card = product.reload.plan_card_settings
    assert_equal "For a quiet start", card["subtitle"]
    assert_equal [ "meter:api_calls" ], card["hide"]
    assert_equal "Someone picks up the phone", card["extras"].first["text"]

    stripe_product = Struct.new(:id, :name, :description, :active, :metadata, keyword_init: true).new(
      id: product.stripe_id,
      name: product.name,
      description: product.description,
      active: true,
      metadata: { "kind" => "plan", "subscription_type" => "studio", "limit_press_kits" => "3" }
    )
    RecordingStudioStripe::UpsertProduct.call(stripe_product)
    card = product.reload.plan_card_settings
    assert_equal "For a quiet start", card["subtitle"]
    assert_equal [ "meter:api_calls" ], card["hide"]
    assert_equal "Someone picks up the phone", card["extras"].first["text"]
  ensure
    RecordingStudioStripe.configuration.client = previous_client
  end

  test "portal redirects to Stripe when a client is set" do
    previous_client = RecordingStudioStripe.configuration.client
    pro = RecordingStudioStripe::Product.find_by!(name: "Pro").monthly_price
    RecordingStudioStripe::ApplySubscription.call(root_recording: @root, price: pro)
    RecordingStudioStripe.configuration.client = RecordingStudioStripe::Testing::Client.new

    post recording_studio_stripe.portal_path

    assert_redirected_to %r{\Ahttps://billing.stripe.test}
  ensure
    RecordingStudioStripe.configuration.client = previous_client
  end

  test "view access can see billing and cannot open the portal" do
    pro = RecordingStudioStripe::Product.find_by!(name: "Pro").monthly_price
    RecordingStudioStripe::ApplySubscription.call(root_recording: @root, price: pro)
    viewer = User.find_or_create_by!(email: "viewer@example.com") do |user|
      user.password = "Password"
      user.password_confirmation = "Password"
    end
    grant_owner_access!(recording: @root, actor: viewer, role: :view)
    sign_out @user
    sign_in viewer
    switch_to_root!(@root)

    get recording_studio_stripe.root_path

    assert_response :success
    refute_includes response.body, "Manage billing on Stripe"
    refute_includes response.body, 'data-fp-style="stripe"'
    refute_includes response.body, "See usage"

    get recording_studio_stripe.usage_path

    assert_response :success
    assert_includes response.body, "AI tokens"
    refute_includes response.body, "Studio usage"
    refute_includes response.body, "Manage billing on Stripe"

    post recording_studio_stripe.portal_path

    assert_response :forbidden
  end

  test "starter does not open generate_image" do
    starter = RecordingStudioStripe::Product.find_by!(name: "Starter").monthly_price
    RecordingStudioStripe::ApplySubscription.call(root_recording: @root, price: starter)

    refute @workspace.billing.unlocked?(:generate_image)
    refute RecordingStudioAccessible.authorized_action?(
      actor: @user,
      action: :generate_image,
      recording: @root
    )
  end

  test "starter does not open generate_image until Pro" do
    get "/"

    assert_response :success
    refute_includes response.body, "What this plan opens"
    refute RecordingStudioAccessible.authorized_action?(
      actor: @user,
      action: :generate_image,
      recording: @root
    )

    pro = RecordingStudioStripe::Product.find_by!(name: "Pro").monthly_price
    RecordingStudioStripe::ApplySubscription.call(root_recording: @root, price: pro)

    assert RecordingStudioAccessible.authorized_action?(
      actor: @user,
      action: :generate_image,
      recording: @root
    )
  end

  test "past due billing offers update card instead of active" do
    pro = RecordingStudioStripe::Product.find_by!(name: "Pro").monthly_price
    RecordingStudioStripe::ApplySubscription.call(
      root_recording: @root,
      price: pro,
      current_period_end: Time.utc(2026, 10, 12)
    )
    @workspace.billing.subscription.update!(status: "past_due")

    get recording_studio_stripe.root_path

    assert_response :success
    assert_includes response.body, "Past due"
    assert_includes response.body, "Update card"
    assert_includes response.body, "recording_studio_stripe/button"
    assert_select '[data-fp-style="stripe"]', text: /Manage billing on Stripe/
    assert_select '[data-fp-style="primary"]', text: /Update card/
    assert_includes response.body, "Update your payment method to keep this workspace on its plan."
    assert_includes response.body, "You’re on Pro."
    refute_includes response.body, "The card for Pro did not go through."
    refute_includes response.body, "Trial ends"
    refute_includes response.body, "Renews in"
    refute_includes response.body, "Renews today"
    assert_includes response.body, "badge-warning-background-color"
    refute_includes response.body, ">Active</"
    assert_select "a[href*='subscription/cancel']", text: "Cancel"
  end

  test "trialing billing shows a trial badge" do
    travel_to Time.utc(2026, 10, 10, 12, 0, 0) do
      pro = RecordingStudioStripe::Product.find_by!(name: "Pro").monthly_price
      RecordingStudioStripe::ApplySubscription.call(
        root_recording: @root,
        price: pro,
        current_period_end: Time.utc(2026, 10, 12)
      )
      @workspace.billing.subscription.update!(status: "trialing")

      get recording_studio_stripe.root_path

      assert_response :success
      assert_includes response.body, "Trial"
      assert_includes response.body, "Trial until October 12, 2026. Then $29/month."
      assert_includes response.body, "$29/month"
      assert_includes response.body, "Trial ends in 2 days"
      assert_includes response.body, "Trial ending soon"
      refute_includes response.body, "$29/month (Trial ends"
      refute_includes response.body, "Trial runs until"
      refute_includes response.body, ">Active</"
      refute_includes response.body, ">Current</"
      assert_includes response.body, "badge-info-background-color"
      refute_includes response.body, "badge-primary-background-color"
      refute_includes response.body, "badge-success-background-color"
      assert_select "h3", text: "Pro"
      assert_includes response.body, "fp-type-body--xs"
      assert_includes response.body, "justify-between"
      trial_at = response.body.index(">Trial</")
      name_at = response.body.index(">Pro</")

      assert trial_at
      assert name_at
      assert_operator name_at, :<, trial_at
    end
  end

  test "current plan card names days until renewal" do
    travel_to Time.utc(2026, 10, 1, 12, 0, 0) do
      pro = RecordingStudioStripe::Product.find_by!(name: "Pro").monthly_price
      RecordingStudioStripe::ApplySubscription.call(
        root_recording: @root,
        price: pro,
        current_period_end: Time.utc(2026, 10, 22)
      )

      get recording_studio_stripe.root_path

      assert_response :success
      assert_includes response.body, "$29/month"
      assert_includes response.body, "Renews in 21 days"
      refute_includes response.body, "$29/month (Renews"
      refute_includes response.body, "Trial ends"
    end
  end

  test "current plan card uses one day and today copy" do
    travel_to Time.utc(2026, 10, 21, 12, 0, 0) do
      pro = RecordingStudioStripe::Product.find_by!(name: "Pro").monthly_price
      RecordingStudioStripe::ApplySubscription.call(
        root_recording: @root,
        price: pro,
        current_period_end: Time.utc(2026, 10, 22)
      )

      get recording_studio_stripe.root_path

      assert_includes response.body, "Renews in 1 day"
      refute_includes response.body, "Renews in 1 days"
      refute_includes response.body, "$29/month (Renews"
    end

    travel_to Time.utc(2026, 10, 22, 12, 0, 0) do
      get recording_studio_stripe.root_path

      assert_includes response.body, "Renews today"
      refute_includes response.body, "$29/month (Renews"
    end
  end

  test "trial plan card uses one day and today copy" do
    travel_to Time.utc(2026, 10, 11, 12, 0, 0) do
      pro = RecordingStudioStripe::Product.find_by!(name: "Pro").monthly_price
      RecordingStudioStripe::ApplySubscription.call(
        root_recording: @root,
        price: pro,
        current_period_end: Time.utc(2026, 10, 12)
      )
      @workspace.billing.subscription.update!(status: "trialing")

      get recording_studio_stripe.root_path

      assert_includes response.body, "Trial ends in 1 day"
      refute_includes response.body, "Trial ends in 1 days"
      refute_includes response.body, "$29/month (Trial ends"
    end

    travel_to Time.utc(2026, 10, 12, 12, 0, 0) do
      get recording_studio_stripe.root_path

      assert_includes response.body, "Trial ends today"
      refute_includes response.body, "$29/month (Trial ends"
    end
  end

  test "cancel confirm names the plan then ends it at period end" do
    pro = RecordingStudioStripe::Product.find_by!(name: "Pro").monthly_price
    RecordingStudioStripe::ApplySubscription.call(
      root_recording: @root,
      price: pro,
      current_period_end: Time.utc(2026, 10, 12)
    )

    get recording_studio_stripe.root_path

    assert_select "a[href*='subscription/cancel']", text: "Cancel"
    refute_select "form[action*='subscription/cancel']"

    get recording_studio_stripe.subscription_cancel_confirm_path, params: { subscription_type: "studio" }

    assert_response :success
    assert_includes response.body, "Cancel Pro?"
    assert_includes response.body, "You keep it until October 12, 2026."
    assert_includes response.body, "Cancel at period end"
    assert_includes response.body, "Keep this plan"
    refute_select "a[aria-label='Close']"
    assert_select "a[href='/billing/'][aria-label='Billing']"

    post recording_studio_stripe.subscription_cancel_path, params: { subscription_type: "studio" }

    follow_redirect!
    assert_predicate @workspace.billing.subscription, :canceling?
    assert_includes response.body, "This plan stays on until the period ends."
    refute_includes response.body, "(Renews"
    refute_includes response.body, "(Trial ends"
  end

  test "stay on plan clears a scheduled switch" do
    starter = RecordingStudioStripe::Product.find_by!(name: "Starter").monthly_price
    pro = RecordingStudioStripe::Product.find_by!(name: "Pro").monthly_price
    RecordingStudioStripe::ApplySubscription.call(root_recording: @root, price: pro)
    @workspace.billing.subscription.update!(scheduled_price: starter)

    get recording_studio_stripe.root_path

    assert_response :success
    assert_includes response.body, "Stay on Pro"
    assert_includes response.body, "Change scheduled"

    post recording_studio_stripe.subscription_keep_path, params: { subscription_type: "studio" }

    follow_redirect!
    refute_predicate @workspace.billing.subscription.reload, :scheduled_downgrade?
    assert_includes response.body, "You’ll stay on this plan."
    assert_includes response.body, ">Active</"
    refute_includes response.body, ">Current</"
    refute_includes response.body, "Change scheduled"
  end

  test "extra pack return asks people to refresh" do
    pro = RecordingStudioStripe::Product.find_by!(name: "Pro").monthly_price
    RecordingStudioStripe::ApplySubscription.call(root_recording: @root, price: pro)

    get recording_studio_stripe.root_path, params: { allowance: "ok" }

    assert_response :success
    assert_includes response.body, "Stripe is confirming that pack. Refresh in a moment."
  end

  test "incomplete checkout wait shows without a live plan" do
    get recording_studio_stripe.root_path, params: { checkout: "ok" }

    assert_response :success
    assert_includes response.body, "Stripe is confirming this plan. Refresh in a moment."
  end

  private

  def assert_plan_cards_share_subgrid_rows(group)
    cards = css_select("[data-plan-group='#{group}'] .fp-card")
    assert_operator cards.size, :>, 1

    cards.each do |card|
      assert_equal "auto", card["data-plan-density"]
      assert_includes card["class"].to_s, "grid-template-rows:subgrid"
      assert_includes card["class"].to_s, "grid-row:span_4"
      assert_includes card.parent["class"].to_s, "md:grid-rows-subgrid"
      assert_includes card.parent["class"].to_s, "row-span-4"
      body = card.element_children.first
      assert_equal 1, card.element_children.size
      assert_includes body["class"].to_s, "md:grid-rows-subgrid"
      assert_includes body["class"].to_s, "row-span-4"
      regions = body.element_children
      assert_equal 4, regions.size
      assert regions[0].at_css("h3")
      assert_includes regions[1]["class"].to_s, "justify-end"
      refute_includes regions[1]["class"].to_s, "justify-start"
      assert_match(/\$\d/, regions[1].text)
      assert_includes regions[2]["class"].to_s, "justify-start"
      assert_match(/Choose plan|Try now|Current plan|Upgrade|Downgrade|Switch now/, regions[2].text)
      assert_equal 1, regions[2].css("button, a.fp-button").size
      inclusions = regions[3]
      details = inclusions.at_css("details")
      assert details
      assert_nil details["open"]
      assert_empty details.css("li")
      assert_equal 1, inclusions.css("ul").size
      assert inclusions.at_css("li")
      forms = card.css("form[action*='checkout']")
      if regions[2].text.match?(/Choose plan|Try now/)
        assert_equal 1, forms.size
      else
        assert_equal 0, forms.size
      end
    end

    grid = cards.first.parent.parent
    assert_includes grid["style"].to_s, "row-gap: 1rem"
  end

  def assert_interval_pill_track
    pills = css_select("[data-fp-style='primary'].fp-pill-button-slots")
    assert_equal 2, pills.size
    pills.each do |pill|
      classes = pill["class"].to_s
      assert_includes classes, "bg-[var(--tabs-pill-list-background-color)]"
      assert_includes classes, "border-[var(--tabs-pill-list-border-color)]"
      assert_includes classes, "p-[var(--pill-padding)]"
      assert_includes classes, RecordingStudioStripe::PlansComponent::PILL_TRACK_CLASS
      assert_nil(pill.ancestors.find { |node| node["class"].to_s.split.include?("fp-on-backdrop") })
      assert pill.at_css("a[aria-current='page']")
    end
  end

  def assert_backdrop_heading_leaves_cards_alone
    assert_select "[data-plans-heading].fp-on-backdrop", count: 1
    assert_select "[data-plan-group-heading] .fp-section-title.fp-on-backdrop", count: 2
    css_select(".fp-card").each do |card|
      refute_includes card["class"].to_s, "fp-on-backdrop"
      assert_nil card.ancestors.find { |node| node["class"].to_s.split.include?("fp-on-backdrop") }
    end
  end
end
