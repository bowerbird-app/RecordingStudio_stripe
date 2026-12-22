# frozen_string_literal: true

RecordingStudioStripe.configure do |config|
  config.layout = lambda { |controller:|
    "application" if controller.devise_controller?
  }
  config.plans_background_image = "/plans-backdrop.svg"
  config.site_admin_recording = lambda {
    admin_root = AdminRoot.find_by(name: "Studio Admin")
    next unless admin_root

    RecordingStudio.root_recording_for(admin_root)
  }
  # Stripe keys: ENV first, then Rails credentials stripe.secret_key /
  # stripe.publishable_key / stripe.webhook_secret. Dummy tests clear them
  # after boot so local mode stays available without keys.
  # Named usage counters. Declare only the meters this host uses.
  # Then set included_<name> and reset_<name> on each plan Product.
  # icon and plan_line are for the public plan card. %{quantity} is shortened (1m, 10k).
  config.meters = {
    "ai_tokens" => { "label" => "AI tokens", "icon" => "sparkles", "unit" => "tokens" },
    "api_calls" => { "label" => "API calls", "icon" => "bolt" },
    "credits" => {
      "label" => "Credits",
      "icon" => "sparkles",
      "plan_line" => "%{quantity} credits each period"
    }
  }
  # Named plan features. Tick them on a Product in Admin.
  # Check with RecordingStudioAccessible.authorized_action?(action: :generate_image, recording: root)
  config.paywalls = {
    "generate_image" => { "label" => "Generate an image", "icon" => "photo" },
    "export_csv" => { "label" => "Export CSV", "icon" => "table-cells" }
  }
  config.subscription_types = {
    "studio" => { "label" => "Studio" },
    "inbox" => { "label" => "Inbox" }
  }
  # Standing caps. aggregation defaults to count (live recordings of recordable_type).
  # The number lives on the Product. Missing or 0 means none on that plan. No billing-period reset.
  # per_item is a ceiling on one item. Omit it and nothing here changes.
  config.limits = {
    "press_kits" => {
      "label" => "Press kits",
      "recordable_type" => "PressKit",
      "subscription_type" => "studio",
      "icon" => "rectangle-stack",
      "plan_line" => "%{quantity} press kits"
    },
    "max_file_bytes" => {
      "label" => "Max file size",
      "aggregation" => "per_item",
      "unit" => "bytes",
      "subscription_type" => "studio",
      "icon" => "document",
      "plan_line" => "Up to %{quantity} per file",
      "no_plan_limit" => 10.megabytes
    },
    "recording_minutes" => {
      "label" => "Recording time",
      "aggregation" => "quantity",
      "unit" => "minutes",
      "subscription_type" => "studio"
    }
  }
end

RecordingStudioStripe.register_limit_usage(:recording_minutes) { 0 }
