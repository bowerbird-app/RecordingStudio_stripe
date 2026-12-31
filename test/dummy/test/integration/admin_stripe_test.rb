# frozen_string_literal: true

require "test_helper"
require "minitest/mock"
require "devise/test/integration_helpers"

class AdminStripeTest < ActionDispatch::IntegrationTest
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

  test "admin stripe section lists Products and past due" do
    get "/admin/sections/stripe"

    assert_response :success
    assert_includes response.body, "Stripe"
    assert_includes response.body, "Products"
    assert_includes response.body, "Past due"
    assert_includes response.body, "Active subscriptions"
    assert_includes response.body, "min-h-28"
    refute_includes response.body, "max-h-28"
    assert_includes response.body, "widget_view_variant=compact"
    assert_includes response.body, "Paywalls"
    assert_includes response.body, "Gates"
    assert_includes response.body, "Products, Prices, gates, and who is paying"
    assert_equal "Stripe", I18n.t("recording_studio.stripe.admin.definitions.section.title")
    assert_equal "New Product", I18n.t("recording_studio.stripe.admin.definitions.products.new_button")

    get "/admin/sections/stripe/widgets/widgets.stripe.past_due", params: {
      widget_usage_index: 0,
      widget_view_variant: "compact"
    }

    assert_response :success
    assert_includes response.body, "text-3xl"
    assert_includes response.body, "min-h-28"
    refute_includes response.body, "max-h-28"
  end

  test "products screen lists the demo catalogue" do
    get "/admin/screens/products"

    assert_response :success
    assert_includes response.body, "Products"
    assert_includes response.body, "New Product"
    assert_includes response.body, "One Product per plan. Extra packs are Products too."

    get "/admin/screens/products/table"

    assert_response :success
    assert_includes response.body, "Pro"
    assert_includes response.body, "Starter"
    assert_includes response.body, "Team"
    assert_includes response.body, "Inbox Pro"
    assert_includes response.body, "Opens"
    assert_includes response.body, "Generate an image"
    assert_includes response.body, "Edit"
  end

  test "paywalls screen lists registered names without a create form" do
    get "/admin/screens/paywalls"

    assert_response :success
    assert_includes response.body, "Paywalls"
    refute_includes response.body, "New paywall"

    get "/admin/screens/paywalls/table"

    assert_response :success
    assert_includes response.body, "generate_image"
    assert_includes response.body, "Generate an image"
    assert_includes response.body, "export_csv"
  end

  test "gates screen lists paywalls limits and meters" do
    get "/admin/screens/gates"

    assert_response :success
    assert_includes response.body, "Gates"
    assert_includes response.body, "Declared paywalls, limits, and meters"
    refute_includes response.body, "Table data"
    refute_includes response.body, "New Meter"
    refute_includes response.body, "New paywall"

    get "/admin/screens/gates/table"

    assert_response :success
    assert_includes response.body, "Paywall"
    assert_includes response.body, "Limit"
    assert_includes response.body, "Meter"
    assert_includes response.body, "generate_image"
    assert_includes response.body, "press_kits"
    assert_includes response.body, "count"
    assert_includes response.body, "ai_tokens"
    assert_includes response.body, "Pro"
    refute_includes response.body, "Not in config"
    refute_includes response.body, "seats"
  end

  test "meter and paywall create routes are gone" do
    get RecordingStudioStripe.configuration.mount_path + "/admin/paywalls/new"

    assert_response :not_found

    assert_no_difference -> { RecordingStudioStripe::Paywall.count } do
      post RecordingStudioStripe.configuration.mount_path + "/admin/paywalls", params: {
        name: "share_link",
        label: "Share a link"
      }
    end
    assert_response :not_found

    get RecordingStudioStripe.configuration.mount_path + "/admin/meters/new"

    assert_response :not_found

    assert_no_difference -> { RecordingStudioStripe::Meter.count } do
      post RecordingStudioStripe.configuration.mount_path + "/admin/meters", params: {
        name: "seats",
        label: "Seats"
      }
    end
    assert_response :not_found
  end

  test "staff can create a Product from the engine form" do
    get RecordingStudioStripe.configuration.mount_path + "/admin/products/new"

    assert_response :success
    assert_includes response.body, "New plan"
    assert_includes response.body, "A plan, or an extra pack."
    assert_includes response.body, "Plan or extra pack"
    assert_includes response.body, "Generate an image"
    assert_includes response.body, "Group"
    assert_includes response.body, "This plan"
    assert_includes response.body, "What they get"
    assert_includes response.body, "Press kits"
    assert_includes response.body, "Pricing card"
    assert_select "[data-controller='flat-pack--collapse']" do
      assert_select "ul.flat-pack-list--orderable[data-controller~='flat-pack--list-orderable']" do
        assert_select "li#plan-card-line-limit-press_kits" do
          assert_select "input[type=hidden][name='plan_card[order][]'][value='limit:press_kits']"
          assert_select "input[type=checkbox][name='plan_card[hide][]'][value='limit:press_kits']:not([checked])"
          assert_select "label", text: "Press kits"
          assert_select "input[name='plan_card[labels][limit:press_kits]'][placeholder='Press kits']"
        end
      end
    end
    assert_includes response.body, "Card lines"
    refute_includes response.body, "Hide on the card"
    refute_includes response.body, "Custom order"
    refute_select "textarea[name='plan_card[order]']"
    assert_includes response.body, "Custom lines"
    assert_includes response.body, "Extra bullets on the pricing card, next to the limits, usage, and features."
    assert_includes response.body, "Fill the blank row and save to add a line."
    assert_includes response.body, "Clear the text on a line and save to remove it."
    assert_includes response.body, "New line"
    assert_includes response.body, "Line text"
    refute_includes response.body, "Add a new line"
    refute_includes response.body, "Extra line"
    assert_includes response.body, "Paid trial"
    assert_includes response.body, "Offer a trial"
    assert_select "input[name='trial_offered'][role=switch]:not([checked])"
    assert_select "[data-recording-studio-stripe--trial-offer-target=fields][hidden]"
    assert_includes response.body, "Trial days"
    assert_includes response.body, "Trial amount in cents"
    assert_select "input[name='trial_days'][placeholder='e.g. 14'][disabled]"
    assert_select "input[name='trial_unit_amount'][placeholder='e.g. 100'][disabled]"
    assert_includes response.body, "They pay this now. The plan price starts when the trial ends."
    assert_includes response.body, "Blank means none. Monthly and yearly share this number."
    assert_includes response.body, "Create"
    assert_select "input[name='plan_card[subtitle]']"
    assert_includes response.body, "Shows under the name on the pricing card."
    assert_select "fieldset legend", text: "New line"
    assert_select "[data-controller='flat-pack--icon-picker']"
    assert_select "input[type='hidden'][name='plan_card[extras][0][icon]'][value='']"
    assert_select "input[type='text'][name='plan_card[extras][0][icon]']", count: 0
    assert_select ".fp-icon-picker__clear"
    assert_includes response.body, "Leave blank for a check."
    refute_includes response.body, "A Flatpack icon name."
    refute_includes response.body, "What this plan opens"
    refute_includes response.body, "On the plan card"
    refute_includes response.body, "Someone picks up the phone"

    assert_difference -> { RecordingStudioStripe::Product.count }, 1 do
      post RecordingStudioStripe.configuration.mount_path + "/admin/products", params: {
        name: "Studio",
        kind: "plan",
        description: "For people who ship every week.",
        paywall_names: %w[generate_image export_csv],
        limits: { press_kits: 4 },
        plan_card: {
          subtitle: "  For people who ship  ",
          hide: [ "meter:api_calls" ],
          order: "limit:press_kits\nmeter:ai_tokens\npaywall:generate_image\nextra:priority",
          extras: {
            "0" => { key: "priority", text: "Someone picks up the phone", icon: "phone" }
          }
        }
      }
    end

    follow_redirect!
    assert_includes response.body, "Studio"
    assert_includes response.body, "Studio is on the catalogue."
    product = RecordingStudioStripe::Product.find_by!(name: "Studio")
    assert_equal "studio", product.subscription_type
    assert_equal %w[export_csv generate_image], product.paywalls.order(:name).pluck(:name)
    assert_equal 4, product.limit_quantity("press_kits")
    card = product.plan_card_settings
    assert_equal "For people who ship", product.card_subtitle
    assert_equal [ "meter:api_calls" ], card["hide"]
    assert_equal %w[limit:press_kits meter:ai_tokens paywall:generate_image extra:priority], card["order"]
    assert_equal "Someone picks up the phone", card["extras"].first["text"]
    assert_equal "phone", card["extras"].first["icon"]
  end

  test "missing Accessible denies Stripe Admin forms" do
    RecordingStudioStripe.stub(:accessible_loaded?, false) do
      get RecordingStudioStripe.configuration.mount_path + "/admin/products/new"
    end

    assert_response :forbidden
    assert_equal "Staff only.", response.body
  end

  test "staff without admin access sees Staff only on engine admin forms" do
    outsider = User.find_or_create_by!(email: "outsider@example.com") do |user|
      user.password = "Password"
      user.password_confirmation = "Password"
    end
    sign_out @user
    sign_in outsider

    get RecordingStudioStripe.configuration.mount_path + "/admin/products/new"

    assert_response :forbidden
    assert_equal "Staff only.", response.body
  end

  test "configured site-admin workspace grants Stripe Admin forms" do
    decoy = AdminRoot.create!(name: "Wrong Admin #{SecureRandom.hex(4)}")
    decoy_recording = RecordingStudio.create_root_recording!(decoy, actor: root_actor)

    previous = RecordingStudioStripe.configuration.site_admin_recording
    RecordingStudioStripe.configuration.site_admin_recording = -> { decoy_recording }
    grant_owner_access!(recording: decoy_recording, actor: @user)

    get RecordingStudioStripe.configuration.mount_path + "/admin/products/new"

    assert_response :success
  ensure
    RecordingStudioStripe.configuration.site_admin_recording = previous
  end

  test "site_admin_recording may return the admin root recordable" do
    previous = RecordingStudioStripe.configuration.site_admin_recording
    admin_root = @admin_root
    RecordingStudioStripe.configuration.site_admin_recording = -> { admin_root }

    get RecordingStudioStripe.configuration.mount_path + "/admin/products/new"

    assert_response :success
  ensure
    RecordingStudioStripe.configuration.site_admin_recording = previous
  end

  test "site_admin_recording whose type lacks stripe_admin denies Stripe Admin forms" do
    workspace = Workspace.find_or_create_by!(name: "Studio Workspace")
    root = RecordingStudio.create_root_recording!(workspace, actor: root_actor)
    refute RecordingStudio.capability_enabled?(:stripe_admin, for: Workspace)

    previous = RecordingStudioStripe.configuration.site_admin_recording
    RecordingStudioStripe.configuration.site_admin_recording = -> { root }

    get RecordingStudioStripe.configuration.mount_path + "/admin/products/new"

    assert_response :forbidden
    assert_equal "Staff only.", response.body
  ensure
    RecordingStudioStripe.configuration.site_admin_recording = previous
  end

  test "Admin stripe section uses the default resolver through Admin context" do
    previous_resolver = RecordingStudioAccessible.configuration.admin_root_resolver
    RecordingStudioAccessible.configuration.admin_root_resolver = lambda do |context: nil|
      RecordingStudioStripe::AdminSupport.default_site_admin_recording_for(context)
    end

    get "/admin/sections/stripe"

    assert_response :success
    assert_includes response.body, "Stripe"
    assert_includes response.body, "Products"
  ensure
    RecordingStudioAccessible.configuration.admin_root_resolver = previous_resolver
  end

  test "default Admin resolver returns nil when access_recording lacks stripe_admin" do
    workspace = Workspace.find_or_create_by!(name: "Studio Workspace")
    root = RecordingStudio.create_root_recording!(workspace, actor: root_actor)
    refute RecordingStudio.capability_enabled?(:stripe_admin, for: Workspace)

    previous = RecordingStudioStripe.configuration.site_admin_recording
    RecordingStudioStripe.configuration.site_admin_recording = nil
    context = Struct.new(:controller, :access_recording).new(self, root)

    assert_nil RecordingStudioStripe::AdminSupport.default_site_admin_recording_for(context)
  ensure
    RecordingStudioStripe.configuration.site_admin_recording = previous
  end

  test "Admin stripe section stays on the admin root when site_admin_recording is unset" do
    previous = RecordingStudioStripe.configuration.site_admin_recording
    RecordingStudioStripe.configuration.site_admin_recording = nil

    get "/admin/sections/stripe"

    assert_response :success
    assert_includes response.body, "Stripe"
  ensure
    RecordingStudioStripe.configuration.site_admin_recording = previous
  end

  test "missing site_admin_recording denies Stripe Admin forms" do
    previous = RecordingStudioStripe.configuration.site_admin_recording
    RecordingStudioStripe.configuration.site_admin_recording = nil

    get RecordingStudioStripe.configuration.mount_path + "/admin/products/new"

    assert_response :forbidden
    assert_equal "Staff only.", response.body

    RecordingStudioStripe.configuration.site_admin_recording = -> { nil }

    get RecordingStudioStripe.configuration.mount_path + "/admin/products/new"

    assert_response :forbidden
    assert_equal "Staff only.", response.body
  ensure
    RecordingStudioStripe.configuration.site_admin_recording = previous
  end

  test "an unconfigured admin root of the same type is not granted" do
    decoy = AdminRoot.create!(name: "Wrong Admin #{SecureRandom.hex(4)}")
    decoy_recording = RecordingStudio.create_root_recording!(decoy, actor: root_actor)

    outsider = User.find_or_create_by!(email: "first-row@example.com") do |user|
      user.password = "Password"
      user.password_confirmation = "Password"
    end
    grant_owner_access!(recording: decoy_recording, actor: outsider)
    sign_out @user
    sign_in outsider

    get RecordingStudioStripe.configuration.mount_path + "/admin/products/new"

    assert_response :forbidden
    assert_equal "Staff only.", response.body
  ensure
    sign_out outsider
    sign_in @user
  end

  test "plans stay on the billing workspace when site_admin_recording is unset" do
    workspace = Workspace.find_or_create_by!(name: "Studio Workspace")
    root = RecordingStudio.create_root_recording!(workspace, actor: root_actor)
    grant_owner_access!(recording: root, actor: @user, role: :admin)
    switch_to_root!(root)

    previous = RecordingStudioStripe.configuration.site_admin_recording
    RecordingStudioStripe.configuration.site_admin_recording = nil

    get "/plans"

    assert_response :success
  ensure
    RecordingStudioStripe.configuration.site_admin_recording = previous
  end

  test "turning the trial switch off clears an existing trial" do
    pro = RecordingStudioStripe::Product.find_by!(name: "Pro")
    assert pro.trial.offered?

    patch RecordingStudioStripe.configuration.mount_path + "/admin/products/#{pro.id}", params: {
      name: "Pro",
      description: pro.description,
      listed: "1",
      paywall_names: pro.paywalls.map(&:name),
      trial_days: "",
      trial_unit_amount: ""
    }

    assert_redirected_to "/admin/screens/products"
    pro.reload
    refute pro.trial.offered?
    assert_nil pro.trial.fee_price
  end

  test "a failed save keeps the trial switch on from submitted params" do
    starter = RecordingStudioStripe::Product.find_by!(name: "Starter")

    patch RecordingStudioStripe.configuration.mount_path + "/admin/products/#{starter.id}", params: {
      name: "Starter",
      trial_offered: "1",
      trial_days: "soon",
      trial_unit_amount: "100"
    }

    assert_response :unprocessable_entity
    assert_select "input[name='trial_offered'][role=switch][checked]"
    refute_select "[data-recording-studio-stripe--trial-offer-target=fields][hidden]"
    assert_select "input[name='trial_days'][value='soon']:not([disabled])"
  end

  test "staff can save a paid trial on a new plan" do
    assert_difference -> { RecordingStudioStripe::Product.count }, 1 do
      post RecordingStudioStripe.configuration.mount_path + "/admin/products", params: {
        name: "Launch",
        kind: "plan",
        description: "Try it first.",
        trial_days: "7",
        trial_unit_amount: "150"
      }
    end

    product = RecordingStudioStripe::Product.find_by!(name: "Launch")
    assert_equal 7, product.trial.days
    assert_equal 150, product.trial.unit_amount
    assert_equal 150, product.trial.fee_price.unit_amount
    assert_equal "Try now", product.trial.checkout_label
    assert_equal "$1.50", product.trial.amount_label
  end

  test "edit Pro fills the trial days and amount" do
    pro = RecordingStudioStripe::Product.find_by!(name: "Pro")
    get RecordingStudioStripe.configuration.mount_path + "/admin/products/#{pro.id}/edit"

    assert_response :success
    assert_select "input[name='trial_offered'][role=switch][checked]"
    refute_select "[data-recording-studio-stripe--trial-offer-target=fields][hidden]"
    assert_select "input[name='trial_days'][value='14']:not([disabled])"
    assert_select "input[name='trial_unit_amount'][value='100']:not([disabled])"
    assert_select "input[name='trial_days'][placeholder='e.g. 14']"
    assert_select "input[name='trial_unit_amount'][placeholder='e.g. 100']"
  end

  test "staff can edit a Product and tick paywalls" do
    starter = RecordingStudioStripe::Product.find_by!(name: "Starter")
    get RecordingStudioStripe.configuration.mount_path + "/admin/products/#{starter.id}/edit"

    assert_response :success
    assert_select "input[name='plan_card[title]'][placeholder='Starter']"
    assert_includes response.body, "Display title"
    assert_includes response.body, "Optional. Leave blank to use the Stripe product name."
    assert_select "input[name='plan_card[subtitle]'][value='For a quiet start']"
    assert_includes response.body, "Shows under the name on the pricing card."
    assert_includes response.body, "Edit Starter"
    assert_includes response.body, "What this plan includes, and what the pricing card says."
    assert_includes response.body, "Name"
    assert_includes response.body, "Features"
    assert_includes response.body, "Trial"
    assert_includes response.body, "Display"
    refute_includes response.body, "Pricing card"
    refute_select "[data-controller='flat-pack--collapse']"
    assert_includes response.body, "Card lines"
    assert_includes response.body, "Custom lines"
    assert_includes response.body, "New line"
    assert_includes response.body, "Line text"
    refute_includes response.body, "Add a new line"
    assert_select "fieldset legend", text: "New line"
    assert_includes response.body, "Save"
    refute_includes response.body, "Paid trial"
    assert_includes response.body, "Trial days"
    assert_includes response.body, "Trial amount in cents"
    refute_includes response.body, "What this plan opens"
    refute_includes response.body, "On the plan card"
    refute_includes response.body, "Save Product"
    refute_includes response.body, "Someone picks up the phone"

    patch RecordingStudioStripe.configuration.mount_path + "/admin/products/#{starter.id}", params: {
      name: "Starter",
      description: starter.description,
      listed: "1",
      paywall_names: %w[export_csv],
      limits: { press_kits: 5 },
      plan_card: {
        title: "  Quiet start  ",
        subtitle: "",
        hide: [ "meter:api_calls" ],
        extras: {
          "0" => { text: "A human answers when you ring", icon: "phone" }
        }
      }
    }

    follow_redirect!
    assert_includes response.body, "Starter is saved."
    assert_equal %w[export_csv], starter.reload.paywalls.order(:name).pluck(:name)
    assert_equal 5, starter.limit_quantity("press_kits")
    assert_equal "Quiet start", starter.card_title
    assert_equal "Quiet start", starter.display_title
    assert_nil starter.card_subtitle
    assert_equal [ "meter:api_calls" ], starter.plan_card_settings["hide"]
    assert_equal "A human answers when you ring", starter.plan_card_settings["extras"].first["text"]
    assert_equal "phone", starter.plan_card_settings["extras"].first["icon"]
    assert_equal "a_human_answers_when_you_ring", starter.plan_card_settings["extras"].first["key"]
  end

  test "edit Team opens the pricing card with one blank extra row" do
    team = RecordingStudioStripe::Product.find_by!(name: "Team")
    get RecordingStudioStripe.configuration.mount_path + "/admin/products/#{team.id}/edit"

    assert_response :success
    assert_includes response.body, "Edit Team"
    assert_includes response.body, "Someone picks up the phone"
    assert_includes response.body, "Custom lines"
    assert_includes response.body, "Line 1"
    assert_includes response.body, "Add a new line"
    assert_includes response.body, "Line text"
    refute_includes response.body, "New line"
    refute_includes response.body, "Pricing card"
    refute_select "[data-controller='flat-pack--collapse']"
    assert_select "fieldset legend", text: "Line 1"
    assert_select "fieldset legend", text: "Add a new line"
    assert_select "input[name='plan_card[extras][0][text]']"
    assert_select "input[name='plan_card[extras][1][text]']"
    assert_select "input[name='plan_card[extras][2][text]']", count: 0
    assert_select "input[type='hidden'][name='plan_card[extras][0][key]']"
    assert_select "[data-controller='flat-pack--icon-picker']", count: 2
    assert_select "input[type='hidden'][name='plan_card[extras][0][icon]'][value='phone']"
    assert_select "input[type='hidden'][name='plan_card[extras][1][icon]'][value='']"
    assert_select "input[type='text'][name='plan_card[extras][0][icon]']", count: 0
    assert_includes response.body, "Leave blank for a check."
  end

  test "allowance Products ignore paywall ticks" do
    assert_difference -> { RecordingStudioStripe::Product.count }, 1 do
      post RecordingStudioStripe.configuration.mount_path + "/admin/products", params: {
        name: "Extra seats",
        kind: "allowance",
        description: "One-time seats.",
        paywall_names: %w[generate_image]
      }
    end

    product = RecordingStudioStripe::Product.find_by!(name: "Extra seats")
    assert_predicate product, :allowance?
    assert_empty product.paywalls
  end

  test "prices screen groups Prices under their Product" do
    get "/admin/screens/prices"

    assert_response :success
    assert_includes response.body, "Prices"
    assert_includes response.body, "Product"
    assert_includes response.body, "Interval"

    get "/admin/screens/prices/table"

    assert_response :success
    assert_includes response.body, "Starter"
    assert_includes response.body, "Pro"
    assert_includes response.body, "month"
    assert_includes response.body, "year"

    get "/admin/screens/prices/table", params: { product: "Starter" }

    assert_response :success
    assert_includes response.body, "Starter"
    refute_includes response.body, ">Pro<"
  end

  test "staff can edit included usage on a Product" do
    product = RecordingStudioStripe::Product.find_by!(name: "Starter")
    get RecordingStudioStripe.configuration.mount_path + "/admin/products/#{product.id}/edit"

    assert_response :success
    assert_includes response.body, "Edit Starter"
    assert_includes response.body, "Included ai tokens"
    assert_includes response.body, "Resets"
    assert_includes response.body, "Save"

    patch RecordingStudioStripe.configuration.mount_path + "/admin/products/#{product.id}", params: {
      name: product.name,
      included: { ai_tokens: "2500000", api_calls: "20000" },
      reset: { ai_tokens: "week", api_calls: "month" }
    }

    follow_redirect!
    product.reload
    assert_equal 2_500_000, product.included_quantity("ai_tokens")
    assert_equal 20_000, product.included_quantity("api_calls")
    assert_equal "week", product.reset_period("ai_tokens")
    assert_equal "month", product.reset_period("api_calls")
  end

  test "staff can create a Price from the engine form" do
    product = RecordingStudioStripe::Product.find_by!(name: "Starter")
    get RecordingStudioStripe.configuration.mount_path + "/admin/prices/new", params: { product_id: product.id }

    assert_response :success
    assert_includes response.body, "New Price"
    assert_includes response.body, "For Starter."
    assert_includes response.body, "Amount in cents"
    assert_includes response.body, "One-time"
    assert_includes response.body, "Week"
    assert_includes response.body, "Create Price"

    assert_difference -> { RecordingStudioStripe::Price.count }, 1 do
      post RecordingStudioStripe.configuration.mount_path + "/admin/prices", params: {
        product_id: product.id,
        unit_amount: "1500",
        currency: "usd",
        interval: "month"
      }
    end

    follow_redirect!
    assert_includes response.body, "Price is live."
    price = RecordingStudioStripe::Price.order(:created_at).last
    assert_equal 1500, price.unit_amount
    assert_equal "month", price.interval
  end

  test "staff can create a weekly Price" do
    product = RecordingStudioStripe::Product.find_by!(name: "Starter")

    assert_difference -> { RecordingStudioStripe::Price.count }, 1 do
      post RecordingStudioStripe.configuration.mount_path + "/admin/prices", params: {
        product_id: product.id,
        unit_amount: "700",
        currency: "usd",
        interval: "week"
      }
    end

    price = RecordingStudioStripe::Price.order(:created_at).last
    assert_equal "week", price.interval
    assert_equal 700, price.unit_amount

    get "/admin/screens/prices"

    assert_response :success
    assert_includes response.body, "Weekly, monthly, yearly, and one-time Prices, grouped under a Product"

    get "/admin/screens/prices/table", params: { interval: "week" }

    assert_response :success
    assert_includes response.body, "week"
    assert_includes response.body, "700"
  end

  test "new Price for an allowance Product shows meter and pack quantity" do
    pack = RecordingStudioStripe::Product.find_by!(name: "AI token packs")
    get RecordingStudioStripe.configuration.mount_path + "/admin/prices/new", params: { product_id: pack.id }

    assert_response :success
    assert_includes response.body, "New Price"
    assert_includes response.body, "For AI token packs."
    assert_includes response.body, "Meter"
    assert_includes response.body, "Allowance quantity"
    assert_includes response.body, "Days until this pack expires"
    refute_includes response.body, "Included ai tokens"
  end

  test "edit Price for an allowance Product shows meter, pack quantity, and expiry" do
    pack = RecordingStudioStripe::Product.find_by!(name: "AI token packs")
    price = pack.prices.first
    get RecordingStudioStripe.configuration.mount_path + "/admin/prices/#{price.id}/edit"

    assert_response :success
    assert_includes response.body, "Edit Price"
    assert_includes response.body, "Meter"
    assert_includes response.body, "Allowance quantity"
    assert_includes response.body, "Days until this pack expires"
    assert_includes response.body, "Save Price"

    patch RecordingStudioStripe.configuration.mount_path + "/admin/prices/#{price.id}", params: {
      meter: "ai_tokens",
      allowance: "5000000",
      expiry_days: "90"
    }

    follow_redirect!
    assert_equal 90, price.reload.expiry_days
  end

  test "meters screen lists names without a create form" do
    get "/admin/screens/meters"

    assert_response :success
    assert_includes response.body, "Meters"
    refute_includes response.body, "New Meter"
    refute_includes response.body, "New meter"

    get "/admin/screens/meters/table"

    assert_response :success
    assert_includes response.body, "ai_tokens"
    assert_includes response.body, "AI tokens"
  end

  test "blank included usage clears the old amount" do
    product = RecordingStudioStripe::Product.find_by!(name: "Starter")
    patch RecordingStudioStripe.configuration.mount_path + "/admin/products/#{product.id}", params: {
      name: product.name,
      included: { ai_tokens: "", api_calls: "20000" },
      reset: { ai_tokens: "month", api_calls: "month" }
    }

    product.reload
    assert_equal 0, product.included_quantity("ai_tokens")
    assert_equal 20_000, product.included_quantity("api_calls")
  end
end
