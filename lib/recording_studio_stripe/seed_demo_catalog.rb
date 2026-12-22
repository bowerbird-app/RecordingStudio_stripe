# frozen_string_literal: true

module RecordingStudioStripe
  class SeedDemoCatalog
    def self.call
      new.call
    end

    def call
      Meter.sync_from_config!
      Paywall.sync_from_config!
      studio_type = typed?("studio") ? "studio" : SubscriptionTypes.keys.first
      starter = upsert_product("Starter", "plan", "A quiet start.", studio_type)
      pro = upsert_product("Pro", "plan", "The usual working plan.", studio_type)
      team = upsert_product("Team", "plan", "Room for the crew.", studio_type)
      tokens = upsert_product("AI token packs", "allowance", "Extra AI tokens for this period.")
      pro.assign_paywalls(%w[generate_image])
      team.assign_paywalls(%w[generate_image])
      seed_studio_caps(starter, pro, team)
      seed_studio_meters(starter, pro, team)
      seed_inbox_plans if typed?("inbox")
      RegisterPaywallActions.call
      seed_prices(starter, pro, team, tokens)
    end

    def seed_studio_meters(starter, pro, team)
      assign_meters(starter, "ai_tokens" => 1_000_000, "api_calls" => 10_000)
      assign_meters(pro, "ai_tokens" => 10_000_000, "api_calls" => 100_000)
      assign_meters(team, "ai_tokens" => 50_000_000, "api_calls" => 500_000)
    end

    def assign_meters(product, included)
      resets = included.keys.index_with { "month" }
      product.assign_meter_allowances(included, resets)
      product.save!
    end

    private

    def seed_studio_caps(starter, pro, team)
      if Limits.known?("press_kits")
        starter.assign_limits("press_kits" => 3)
        starter.save!
        pro.assign_limits("press_kits" => 10)
        pro.save!
        team.assign_limits("press_kits" => 25)
        team.save!
      end
      seed_file_size_caps(starter, pro)
      assign_card(starter, "For a quiet start")
      assign_card(pro, "For the usual week")
      assign_card(
        team,
        "For the whole crew",
        extras: [
          { "key" => "priority", "text" => "Someone picks up the phone", "icon" => "phone" }
        ]
      )
    end

    def seed_file_size_caps(starter, pro)
      return unless Limits.known?("max_file_bytes")

      starter.assign_limits("max_file_bytes" => 50.megabytes)
      starter.save!
      pro.assign_limits("max_file_bytes" => 2.gigabytes)
      pro.save!
    end

    def seed_prices(starter, pro, team, tokens)
      upsert_price(starter, 900, "month", {})
      upsert_price(starter, 9000, "year", {})
      upsert_price(pro, 2900, "month", {})
      upsert_price(pro, 29_000, "year", {})
      upsert_price(team, 7900, "month", {})
      upsert_price(team, 79_000, "year", {})
      upsert_price(tokens, 1000, nil, { "meter" => "ai_tokens", "allowance" => "5000000", "expiry_days" => "365" })
      upsert_price(tokens, 3000, nil, { "meter" => "ai_tokens", "allowance" => "20000000", "expiry_days" => "365" })
      offer_trial(pro)
    end

    # A paid trial creates a Stripe price. Skip that when there is no secret key
    # outside local mode, so db:prepare can finish. Checkout still raises later.
    def offer_trial(product)
      configuration = RecordingStudioStripe.configuration
      return unless configuration.stripe_configured? || configuration.local_mode?

      AssignTrial.call(product: product, days: 14, unit_amount: 100)
    end

    def seed_inbox_plans
      inbox = upsert_product("Inbox", "plan", "Keep an eye on what people send.", "inbox")
      inbox_plus = upsert_product("Inbox Plus", "plan", "More room in the inbox.", "inbox")
      inbox_pro = upsert_product("Inbox Pro", "plan", "The inbox that can take it.", "inbox")
      inbox_plus.assign_paywalls(%w[export_csv])
      inbox_pro.assign_paywalls(%w[export_csv])
      assign_card(inbox, "For what people send")
      assign_card(inbox_plus, "For a busier inbox")
      assign_card(inbox_pro, "For the full inbox")
      assign_meters(inbox, "api_calls" => 5_000)
      assign_meters(inbox_plus, "api_calls" => 50_000)
      assign_meters(inbox_pro, "api_calls" => 200_000)
      upsert_price(inbox, 2500, "month", {})
      upsert_price(inbox, 25_000, "year", {})
      upsert_price(inbox_plus, 5000, "month", {})
      upsert_price(inbox_plus, 50_000, "year", {})
      upsert_price(inbox_pro, 9000, "month", {})
      upsert_price(inbox_pro, 90_000, "year", {})
    end

    def assign_card(product, subtitle, extras: nil)
      settings = { "subtitle" => subtitle }
      settings["extras"] = extras if extras
      product.assign_plan_card(settings)
      product.save!
    end

    def typed?(key)
      SubscriptionTypes.known?(key) && SubscriptionTypes.configured?
    end

    def upsert_product(name, kind, description, subscription_type = nil)
      product = Product.find_or_initialize_by(name: name, kind: kind)
      type = SubscriptionTypes.normalize(subscription_type)
      product.stripe_id ||= "prod_local_#{name.parameterize.underscore}"
      product.description = description
      product.active = true
      product.listed = kind == "plan"
      product.subscription_type = type
      kept = (product.metadata || {}).stringify_keys.slice("plan_card")
      product.metadata = { "kind" => kind, "subscription_type" => type }.merge(kept)
      product.save!
      product
    end

    def upsert_price(product, unit_amount, interval, metadata)
      price = product.prices.find_or_initialize_by(unit_amount: unit_amount, interval: interval)
      price.stripe_id ||= "price_local_#{product.name.parameterize.underscore}_#{interval || 'once'}_#{unit_amount}"
      price.currency = "usd"
      price.metadata = metadata
      price.active = true
      price.save!
      price
    end
  end
end
