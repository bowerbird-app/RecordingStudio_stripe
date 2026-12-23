# frozen_string_literal: true

RecordingStudioStripe.configure do |config|
  # Keys come from ENV first, then Rails encrypted credentials:
  #   ENV["STRIPE_SECRET_KEY"].presence || Rails.application.credentials.dig(:stripe, :secret_key).presence
  #   ENV["STRIPE_PUBLISHABLE_KEY"].presence || Rails.application.credentials.dig(:stripe, :publishable_key).presence
  #   ENV["STRIPE_WEBHOOK_SECRET"].presence || Rails.application.credentials.dig(:stripe, :webhook_secret).presence
  # Blank or whitespace-only ENV values fall through to credentials.
  # Assign config.secret_key, config.publishable_key, or config.webhook_secret
  # here only when this host needs a different value.
  # Keys may be blank. The app boots. Outside local mode, a missing webhook
  # secret makes /webhooks/stripe return 503. A missing secret key disables
  # checkout, the portal, and admin sync. Set require_secrets = true, or
  # RECORDING_STUDIO_STRIPE_REQUIRE_SECRETS=1, to raise on a production boot.
  # Unsigned webhooks are accepted only in development or test local mode.
  # Named usage counters. The map starts empty. Declare only the meters this host uses.
  # Then set included_<name> and reset_<name> on each plan Product.
  # icon and plan_line are for the public plan card. %{quantity} is shortened (1m, 10k).
  # config.meters = {
  #   "ai_tokens" => {
  #     "label" => "AI tokens",
  #     "icon" => "sparkles",
  #     "plan_line" => "%{quantity} AI tokens each period"
  #   },
  #   "api_calls" => { "label" => "API calls", "icon" => "bolt" },
  #   "credits" => {
  #     "label" => "Credits",
  #     "icon" => "sparkles",
  #     "plan_line" => "%{quantity} credits each period",
  #     "display" => "percent"
  #   }
  # }
  # display is count (default, "3 of 4") or percent ("75%"). Byte caps in count mode stay sizes.
  # config.usage_costs = {
  #   "ai.jev" => 1,
  #   "web.brave" => 5
  # }
  # Named plan features. Tick them on a Product in Admin.
  # Check with RecordingStudioAccessible.authorized_action?(action: :generate_image, recording: root)
  # config.paywalls = {
  #   "generate_image" => { "label" => "Generate an image", "icon" => "photo" },
  #   "export_csv" => { "label" => "Export CSV", "icon" => "table-cells" }
  # }
  # Optional. Omit this to keep one live plan per workspace.
  # Each plan Product belongs to one type. A workspace can hold one live plan per type.
  # config.subscription_types = {
  #   "studio" => { "label" => "Studio" },
  #   "inbox" => { "label" => "Inbox", "downgrade_timing" => "immediately" }
  # }
  # downgrade_timing is at_period_end (the default) or immediately.
  # at_period_end schedules a downgrade and cancels at period end.
  # immediately switches the Stripe Price now, with proration, and cancel ends the subscription now.
  # Standing caps. The number lives on the Product. Missing or 0 means none on that plan.
  # aggregation defaults to count: live recordings of recordable_type. No billing-period reset.
  # quantity is a current total. Register how to read it. Enforce it with with_capacity!.
  # per_item is a ceiling on one item. ceiling is nil when the plan omits limit_<name>.
  # no_plan_limit is optional on count, quantity, and per_item. It applies only with no live plan.
  # A live plan's limit_<name> wins. Blank or 0 on that plan means none, with no fallback.
  # Count and quantity use it as included. Per-item uses it as the ceiling. Enforce per-item with enforce_item!.
  # Do not reuse a plan group name as a limit name unless they are the same thing.
  # config.limits = {
  #   "press_kits" => {
  #     "label" => "Press kits",
  #     "recordable_type" => "PressKit",
  #     "aggregation" => "count",
  #     "subscription_type" => "studio",
  #     "icon" => "rectangle-stack",
  #     "plan_line" => "%{quantity} press kits"
  #   },
  #   "storage_bytes" => {
  #     "label" => "Storage",
  #     "aggregation" => "quantity",
  #     "unit" => "bytes",
  #     "subscription_type" => "studio",
  #     "no_plan_limit" => 1.gigabyte,
  #     "action" => "upgrade",
  #     "display" => "count"
  #   },
  #   "credits_balance" => {
  #     "label" => "Credits",
  #     "aggregation" => "quantity",
  #     "subscription_type" => "studio",
  #     "action" => "purchase",
  #     "action_label" => "Buy credits",
  #     "action_url" => "/credits"
  #   },
  #   "max_file_bytes" => {
  #     "label" => "Max file size",
  #     "aggregation" => "per_item",
  #     "unit" => "bytes",
  #     "subscription_type" => "studio",
  #     "plan_line" => "Up to %{quantity} per file",
  #     "no_plan_limit" => 10.megabytes
  #   }
  # }
  # RecordingStudioStripe.register_limit_usage(:storage_bytes) do |root_recording|
  #   MyStorageGem.current_bytes_for(root_recording)
  # end
  # Decorative backdrop for /plans. Blank leaves that page unchanged.
  # config.plans_background_image = "/plans-backdrop.svg"
  # /plans title and subtitle. nil follows the locale. "" hides the subtitle.
  # config.plans_title = "Pricing"
  # config.plans_subtitle = "Pick a plan. You can switch later."
  # Logged-out /plans. Off by default. A signed-in visit with a billing root stays on checkout.
  # public_plans_signup_path is a host path, or a zero-argument callable (instance_exec
  # on the plans controller). Sign up does not add a plan or return_to.
  # config.public_plans = true
  # config.public_plans_signup_path = "/users/sign_up"
  # Required for Stripe Admin forms. Return the site-admin workspace recording
  # (or the admin root recordable). A zero-argument callable runs as instance_exec
  # on the controller. A callable may take controller or controller:. Missing or
  # nil denies those screens.
  # config.site_admin_recording = lambda {
  #   admin_root = AdminRoot.find_by(name: "Studio Admin")
  #   next unless admin_root
  #
  #   RecordingStudio.root_recording_for(admin_root)
  # }
  # config.limit_reached_path = "/plans"
  # config.usage_path = "/billing/usage"
  # config.automatic_tax = true
  # config.allow_promotion_codes = true
end
