# Recording Studio Stripe

Stripe billing for Recording Studio roots. Stripe owns money. This gem owns the Rails layer that lets a workspace decide quickly:

```ruby
account.billing.line(:studio).meter(:ai_tokens).remaining
account.billing.limit(:press_kits).available?(1)
account.billing.unlocked?(:export_csv)
```

Meters spend the current reset window (`included + purchased - usage`). Limits count how many of a type exist under the workspace (not trashed). Omit `config.subscription_types` and `account.billing.meter(:ai_tokens)` still talks to the one live plan.

This is a Stripe gem. It does not wrap other processors, invent wallets, or calculate tax. Turn Stripe Tax on in the Dashboard if you charge in the US or EU.

## What you get

- Stripe Products and Prices, including monthly and annual
- Optional plan groups (`config.subscription_types`) so one workspace can hold more than one live plan on the same Customer
- Checkout for a Customer
- Upgrade now with Stripe proration, after a confirmation of the new price
- Downgrade at the next renewal, after the same confirmation page. A plan group can set `downgrade_timing: :immediately` to switch the Stripe Price now, with proration
- Cancel at period end, after a confirmation that names the plan and the end date. That same `immediately` setting ends the subscription now
- Included usage on a Product (`included_ai_tokens`, `reset_ai_tokens` metadata)
- Standing inventory limits on a Product (`limit_press_kits` metadata) for how many of a type can exist, plus an opt-in per-item ceiling (`limit_max_file_bytes`) for one file or one item
- Extra packs as one-time Prices (`meter`, `allowance`, `expiry_days` metadata)
- Optional paid or $0 trial on a plan Product (`trial_days`, `trial_unit_amount`, plus a one-time `kind=trial_fee` Price)
- Customer pricing page, billing page, and usage page
- Manage billing on Stripe on `/billing` opens the Stripe Customer Portal for invoices and cards
- Usage at `/billing/usage` for standing caps and period meters
- `PlansComponent` for those cards, centered by default (`align: :center`). Default `density: :auto` draws a compact row on a phone and, from the `md` breakpoint, four subgrid rows so the name, the price, the button, and the feature list line up. `density: :cards` keeps the tall card on a phone. `density: :rows` keeps the compact row at every width
- `UsageComponent` for caps and meters on a host screen
- Recording Studio Admin section for Products, Prices, Gates, Meters, Paywalls, Customers, and Subscriptions. Gates lists declared paywalls, limits, and meters. Meter and paywall names come from config. Product and Price screens still edit plan numbers. Plan edit Save sits above the Name, Features, Trial, and Display tabs and turns primary when the form has unsaved changes. Display shows a live customer card from those unsaved fields
- Named paywalls on a Product, checked with Accessible `authorized_action?`
- Stripe webhooks that keep the local projection honest

## Install

```ruby
# Gemfile
gem "recording_studio", "~> 7.8", github: "bowerbird-app/RecordingStudio", tag: "v7.8.0"
gem "recording_studio_stripe", github: "bowerbird-app/RecordingStudio_stripe"
gem "recording_studio_accessible", "~> 0.56", github: "bowerbird-app/RecordingStudio_accessible", tag: "v0.56.0"
gem "flat_pack", "~> 0.2", github: "bowerbird-app/flatpack", tag: "v0.2.1"
gem "view_component", "4.19.0"
```

This gem requires `recording_studio` `>= 7.0, < 8.0`, Accessible `>= 0.43.1, < 1.0`, `view_component` `>= 4.14, < 5`, and `flat_pack` `>= 0.2.1`. The pins above load Recording Studio `7.8.0`, Accessible `0.56.0`, and FlatPack `0.2.1`. FlatPack `0.1.x` does not satisfy the gemspec. The admin product form uses `FlatPack::IconPicker`, which shipped in `0.2.1`. Hosts moving from FlatPack `0.1` to `0.2` must remove the manual `flat_pack/heroicons` importmap pin and any `flat-pack--icon` controller registration. FlatPack `0.1.360` or newer lets UsageMeter take `limit: 0` and lets Button submit a form with `url:`. Reload Flatpack CSS and JavaScript so `flat-pack--icon-picker` loads. An importmap that pins Flatpack controllers with `pin_all_from` picks up the controller file. An esbuild host that copied the register list adds `icon_picker_controller` and registers `flat-pack--icon-picker`. Count limits use `Recording.kept`. This gem does not declare Trashable. Development pins Trashable `v1.2.3` with `require: false`. Hosts MUST run the 7.4, 7.5, and 7.7 migrations if they have not (`20261116230000_add_recording_studio_recordings_root_type_creation_index`, `20261117120000_enforce_recording_studio_recording_root_invariant`, and `20261117200000_replace_recording_studio_recordings_root_index`). The dummy app does not add those migrations.

`account.billing` creates the workspace root with `RecordingStudio.create_root_recording!` when that root is missing. The actor is `RecordingStudio.configuration.actor`, the same as any other write. That first call appends one `created` event. A later call returns the same root and does not append another event. `config.authorize_write` receives `root_recording: nil` for that create, so a persisted actor has to be allowed to open a root.

`config.layout` chooses the screen chrome for this engine. `nil` uses `RecordingStudio.configuration.layout`, then `"recording_studio/default_layout"`. A String is a layout name. `false` renders with no layout. A callable must take `controller:` and return a String, `nil`, or `false`.

```ruby
RecordingStudioStripe.configure do |config|
  config.layout = "billing"
end
```

Page titles are `content_for :title` and `content_for :subtitle`. The default layout draws one heading above the page. Change plan and cancel keep a `flat_pack_page_nav` back button. `/plans`, `/billing`, `/billing/usage`, and the not-configured page do not draw a top-nav close control. Extra actions go through `register_page_nav` or `content_for :page_nav_right`. `/plans` centers its title and subtitle in `PlansComponent` and does not set `content_for :title`, so the layout does not draw a second heading. That heading and each group heading use `fp-on-backdrop`. FlatPack changes their color only when the layout has a background image. Plan cards sit outside the class and keep their surface text. `config.plans_title` and `config.plans_subtitle` default to nil and then follow the locale (`Pricing`, and `Monthly or yearly. You can switch later.` when two or more intervals are on offer). A set value wins. `plans_subtitle` of `""` hides that line. When the default subtitle is in use and the displayed plans offer fewer than two intervals, the page uses `plans.subtitle_single_interval` (`Pick a plan. You can switch later.`).

`recording_studio_background_image(url)` sets `content_for :background_image`. Recording Studio's default layout renders that URL with `image_tag` (`alt=""`, `decoding="async"`, `fetchpriority="low"`) inside the `FlatPack::PageLayout` background slot. It does not set `loading`. A blank URL leaves the page unchanged. `/plans` passes `config.plans_background_image`. That setting defaults to nil. `recording_studio_page_width(:wide)` sets `content_for :page_width`. Allowed values are `:narrow`, `:default`, `:wide`, and `:full`. A blank value stays `:default`.

`config.public_plans` defaults to false. `/plans` then requires a signed-in actor and a billing root. Set it to true and set `config.public_plans_signup_path` to a host path such as `"/users/sign_up"`, or to a zero-argument callable. The callable runs with `instance_exec` on the plans controller, so it can call `main_app`. A request with no actor, or with an actor and no billing root, skips the root, actor, and role checks and renders this same page. A host `authenticate_user!` filter is skipped for that guest request when the host defined one. Cards list active plan products and active prices. Each card's button is Sign up. The link is exactly `public_plans_signup_path`. The gem does not add a plan or `return_to`. Guest HTML has no subscription, checkout form, portal form, Stripe price id, or customer id. A signed-in visit that still has a billing root keeps the workspace page, including checkout. Checkout, the portal, and the rest of billing stay behind sign-in. Pass `guest: true` and `signup_href:` to `PlansComponent` when a host screen does the same thing.

Checkout `success_url` and `cancel_url` are built from the request scheme, host, and port plus `config.success_path` and `config.cancel_path`. Those paths must be site-relative (`/billing`, not `//other.example`).

```bash
bin/rails generate recording_studio_stripe:install
bin/rails generate recording_studio_stripe:migrations
bin/rails db:migrate
```

Include billing on the workspace root:

```ruby
class Workspace < ApplicationRecord
  recording_studio_recordable label: "Workspace", root: true
  include RecordingStudioStripe::Billable
end
```

Routes from the install generator:

```ruby
draw_recording_studio_stripe
```

That mounts billing at `/billing`, usage at `/billing/usage`, pricing at `/plans`, and webhooks at `/webhooks/stripe`.

Turn on the Customer Portal in the Stripe Dashboard. Manage billing on Stripe mints a portal session for the workspace Customer and sends the browser to Stripe. The button uses the gem's `:stripe` Flatpack style. The gem does not copy invoices or cards. Leave keys blank in dummy and the button still shows after a local checkout, then flashes instead of calling Stripe.

Render the same plan cards on a host screen. Pass `groups:` from `Catalog.plan_groups` when you sell more than one kind of plan:

```erb
<% intervals = RecordingStudioStripe::PlanIntervals.from(params) %>
<%= render RecordingStudioStripe::PlansComponent.new(
  groups: RecordingStudioStripe::Catalog.plan_groups.map { |group|
    key = group[:key]
    group.merge(
      subscription: account.billing.line(key).subscription,
      **intervals.hrefs_for(key) { |query| plans_path(**query) }
    )
  },
  align: :center,
  density: :auto
) %>
```

A single-type host can still pass `products:`, `subscription:`, `weekly_href`, `monthly_href`, and `yearly_href`. `hrefs_for` already includes `weekly_href`. A pill shows only when that group has a Price for it. The pill bar itself stays off until that group offers two or more intervals. `stripe_plan_intervals(products)` returns those intervals. Pass `intervals:` to limit them, for example `%w[month year]`. When the requested interval is not in that list, the cards use the first interval that is. The card row keeps Products that have a Price for the interval on screen. `align: :center` is the default and centers the title, subtitle, and interval pills. Pass `align: :left` if the host screen needs that. Copy inside each card stays left either way. `density: :auto` is the default. On a phone each plan is a compact row. The name stays on one line, the marketing subtitle hides, the price is smaller, and the features sit behind What’s included. From the `md` breakpoint those cards share four subgrid rows again, and the feature list stays open. The grid is one column on a phone, two from `md`, and three from `lg`. Pass `density: :cards` to keep the tall card on a phone. Pass `density: :rows` to keep the compact row at every width. That stacks the plans in a list with a small gap. `PlanCardComponent` defaults to `density: :cards`. Pass `density:` when a host renders that card itself. `config.layout` is the engine layout. It does not choose density. An unknown density raises `ArgumentError`. Group titles such as Studio and Inbox only render when more than one type has Products. Week is `/wk` on the card. `?interval=week` and `?interval[studio]=week` select it. Default view stays monthly.

Set `STRIPE_SECRET_KEY`, `STRIPE_PUBLISHABLE_KEY`, and `STRIPE_WEBHOOK_SECRET` for live checkout and signed webhooks. Each key is read from ENV first. When the ENV value is blank or unset, the gem reads Rails encrypted credentials: `stripe.secret_key`, `stripe.publishable_key`, and `stripe.webhook_secret`. Leave the keys blank in development or test to click through locally. Production boots without them. Hosts can still assign `config.secret_key`, `config.publishable_key`, or `config.webhook_secret` in the initializer.

## Running without keys

Installing the gem does not require Stripe keys. Boot, `db:migrate`, `tailwindcss:build`, and asset builds keep going. Outside local mode the gem logs one warning that names each missing variable and what it turns off. It never logs the values. Local mode (development or test, no secret key and no client) stays quiet.

| Key | When it is missing | Status |
| --- | --- | --- |
| `STRIPE_WEBHOOK_SECRET` | Outside local mode, `POST /webhooks/stripe` returns before reading the body and stores nothing. Local mode still accepts unsigned JSON. A bad or missing signature stays 400 once the secret is set. Production never accepts an unsigned event. | 503 |
| `STRIPE_SECRET_KEY` | Checkout, the billing portal, and admin sync raise `NotConfigured` (`MissingStripeKey`) when called. HTML shows “Billing isn't set up”. JSON returns `{ "error": "Billing isn't set up" }`. The demo catalogue seed still writes local plans and skips the paid-trial Stripe price, so `db:prepare` can finish. | 503 |
| `STRIPE_PUBLISHABLE_KEY` | Not used to boot, migrate, build assets, or take a payment on the server. | none |

`stripe_configured?` is true when a secret key or client is present. `webhook_configured?` is true when the webhook secret is present. `configured?` is both. `missing_secrets` returns env var names only. `RecordingStudioStripe.configured?` and `RecordingStudioStripe.webhook_configured?` read the same flags. `to_h` includes `configured`.

`config.require_secrets` defaults to false. Set it to true, or set `RECORDING_STUDIO_STRIPE_REQUIRE_SECRETS=1`, and a production boot raises `MissingWebhookSecret` or `MissingStripeKey` when that secret is missing. `assets:precompile`, `assets:clean`, `assets:clobber`, `tailwindcss:build`, `tailwindcss:watch`, and a boot with `SECRET_KEY_BASE_DUMMY` skip the raise and the warning.

Named usage counters start empty. Declare the meters this host uses in `config.meters`, then set `included_<name>` and `reset_<name>` (`week`, `month`, or `year`) on each plan Product. Optional `unit` on a meter is a free-form label, such as `tokens`. `Meter#unit` reads it from configuration. Admin included-amount fields append that unit when it is present. Optional `icon` and `plan_line` on meters, paywalls, and limits are the words and icons on the public plan card.

To sell two plans at once, name the groups:

```ruby
RecordingStudioStripe.configure do |config|
  config.subscription_types = {
    "studio" => { "label" => "Studio" },
    "inbox" => { "label" => "Inbox" }
  }
end
```

Each plan Product belongs to one group. A workspace holds one live Stripe Subscription per group, still one Customer. `account.billing.line(:studio).subscription` is that group's plan. `account.billing.unlocked?(:export_csv)` is true if any live plan opens it. Use `billing.line(:inbox).unlocked?(:export_csv)` when the feature belongs to one group.

A `past_due` plan still counts as subscribed. Paywalls stay open and standing caps stay on that plan until Stripe marks it canceled. That is the grace period. Billing shows **Past due** and **Update card** so people can fix the card in Stripe.

A complimentary plan never touches Stripe. Staff create it in Admin (name, description, plan group, paywalls, standing limits, and an included amount plus reset period per meter) and grant it to a workspace. It stays active until staff revoke it. There is no expiry date. It opens the same paywalls, standing limits, and included meters as a paid plan. It does not appear on `/plans` or on Cents per credit. Billing shows **Complimentary** and hides Manage billing on Stripe and Cancel. The person can still choose a paid plan. Checkout starts a normal Stripe session, and the complimentary row is canceled when that paid subscription becomes active. A grant is refused while a paid subscription in that plan group is still live.

`account.billing.meter(:ai_tokens)` uses the live plan that includes that meter. Prefer `account.billing.line(:studio).meter(:ai_tokens)` when two plans both include it. New usage rows store that plan group. Call `spend` when the work must not run over the included amount. `record` still writes the fact after the work happened, even if that puts usage over remaining.

A `credits` meter can price several operations without a separate quota for each one. Set `included_credits` and `reset_credits` on the plan Product. A one-time pack uses `meter` `credits` and `allowance` for the pack size, plus optional `expiry_days` (default 365). Remaining credits are the current window’s plan include, plus unexpired packs, minus weighted usage.

```ruby
config.meters = {
  "credits" => {
    "label" => "Credits",
    "icon" => "sparkles",
    "plan_line" => "%{quantity} credits each period",
    "display" => "percent"
  }
}

config.usage_costs = {
  "ai.jev" => 1,
  "web.brave" => 5
}
```

```ruby
account.billing.line(:pressbot).spend_usage(
  key: "web.brave",
  quantity: 1,
  idempotency_key: "search:123"
)
```

`spend_usage` multiplies the quantity by the configured rate and spends that many credits. The usage row stores the key, the source quantity, and the rate from that call. A later change to `usage_costs` does not rewrite the row. Those source fields belong on the `credits` meter. Passing them to another meter raises `ArgumentError`. `RecordingStudioStripe.usage_cost("web.brave")` returns the rate. `billing.line(:pressbot).usage_cost(key:, quantity:)` returns the credits that spend would use, and `usage_available?` checks the line without writing a row. When more than one live plan holds credits, call `billing.line`. `billing.spend_usage` raises `AmbiguousSubscriptionLine` in that case. When more than one subscription type is configured and no live plan holds credits, it raises `SubscriptionLineRequired`. The idempotency key is unique for the workspace, not for each line. Use a fresh request id for each operation. Reusing a key returns the original usage row.

### Bill AI usage in credits

[Recording Studio AI](https://github.com/bowerbird-app/RecordingStudio_AI) 0.21.0 prices each attempt and calls two host hooks. This gem does not know about that gem. Wire the hooks to the credits meter. `usage_precheck` runs before the provider call. `usage_handler` runs after it, with a whole positive `credits` integer. A failed attempt that reported usage is still charged. The same key must not charge twice.

```ruby
config.usage_precheck = lambda do |attribution:, minimum:|
  RecordingStudioStripe::Billing
    .for_recording(attribution.root_recording)
    .line(:pressbot)
    .credits_available?(minimum:)
end

config.usage_handler = lambda do |credits:, breakdown:, idempotency_key:, attribution:|
  RecordingStudioStripe::Billing
    .for_recording(attribution.root_recording)
    .line(:pressbot)
    .record_credits(amount: credits, breakdown:, idempotency_key:)
end
```

`credits_available?(minimum:)` is true when the credits meter's remaining is at least `minimum`. `minimum` is a whole integer of 1 or more. The compare does not coerce floats.

`record_credits` writes that many credits on the credits meter. It does not check the remaining balance, because the work already ran. It does not call Stripe. `amount` is a positive integer. `breakdown` is a Hash stored as JSON and is not read back for pricing. The serialized Hash must be 16KB or smaller, and keys are stored as strings. `idempotency_key` is required. Keys from Recording Studio AI look like `ai-attempt:<id>`, `ai-batch-item:<id>`, and `ai-hosted-agent-turn:<id>`. The usage row stores `usage_key` `ai`, the amount in `quantity`, and leaves `source_quantity` and `credit_rate` empty. A repeated key returns the first row and writes nothing. A repeat with a different amount returns that same row, logs a warning, and does not overwrite it. There is no actor check and no charge screen. Call `billing.line` when the workspace can hold more than one plan. `billing.record_credits` follows the same line rules as `billing.spend_usage`.

`/billing/usage` shows each meter and standing cap with `FlatPack::Billing::UsageMeter`. The line is usage of the cap, such as `63 of 100`. The bar warns at 80% and turns danger at the cap. Over the total, the line keeps the real usage (`150 of 100`). A cap of 0 is a muted line, not a bar and not Unlimited. A nil cap is Unlimited. Count and quantity caps use 0 for none. A meter that mixes plan include and extra packs names both in the meter's description. The pack checkout card does not draw a meter.

Admin Stripe has a read-only **Cents per credit** screen. For each active price that grants credits, cents per credit is the price amount divided by the credits on that price. A pack is a one-time allowance price with `meter` `credits`. A plan price uses the Product’s `included_credits` and `reset_credits`, so an annual Price with a monthly reset counts twelve windows. The figure is before tax and coupons. A plan row says the whole price is treated as the credit price. Trial prices, `kind=trial_fee` prices, $0 prices, prices with no credits, and inactive prices are left out. The cheapest price in each currency is marked. Prices in different currencies are not compared.

Pay, change plan, cancel, resume, extra packs, and Manage billing on Stripe need Accessible `:admin` on the workspace. `:view` can still read `/plans`, `/billing`, and `/billing/usage`. `:edit` cannot charge the workspace.

Named plan features live in `config.paywalls`. The gem writes those rows on boot. Staff tick which paywalls a Product opens. Monthly and yearly Prices on the same Product share them. Extra packs do not. Then:

```ruby
RecordingStudioAccessible.authorized_action?(
  actor: current_user,
  action: :generate_image,
  recording: current_root_recording
)
```

That is true when the actor has `:view` on the workspace root **and** a live plan Product includes that paywall. Meter spend stays `available?` before the work, or `spend` to check and write in one call. `record` logs usage that already happened. Buying Pro does not grant `:admin`.

Standing caps live in `config.limits`. The number sits on the Product as `limit_<name>`, so monthly and yearly of the same plan share it. Missing or 0 means none on that plan. There is no billing-period reset. `aggregation` defaults to `count`.

A count limit is how many live recordings of `recordable_type` can exist under the workspace, including nested ones. Trashed rows do not count. Creating another, restoring one from trash, or moving one into a full workspace raises `RecordingStudioStripe::PlanLimitReached` (HTML redirects to `/plans`, or `config.limit_reached_path`; JSON is 403). That gate only runs under a root that enabled `:stripe`, and only for count limits. Downgrades do not delete extras; `over?` is true until they archive.

A quantity limit is a current total, such as stored bytes. Leave `recordable_type` off. Register how to read that total. This gem does not measure it, and a Recording create does not enforce it. Call `with_capacity!` around the write so the check and the write share one transaction and, on Postgres, one advisory lock for that root and limit. `enforce!` is the same check when you are already inside that transaction. A later separate write can still race.

A per-item limit is a ceiling on one item, such as the largest file a workspace can upload. Set `aggregation` to `"per_item"`. Leave `recordable_type` off. There is no usage reader. `ceiling` is the live plan's `limit_<name>` (`Subscription.current_for`, so a `past_due` plan still counts). When that plan omits the key, `ceiling` is nil. nil means this gem is not capping the item. The consumer applies its own code max. A workspace with no live plan, including a canceled plan, gets `no_plan_limit` when you set that positive integer, and nil when you do not. `allows?(amount)` is true when `ceiling` is nil or `amount` is within it. `enforce_item!` raises `PlanLimitReached` and does not take a lock. `used`, `remaining`, `over?`, `available?`, `enforce!`, and `with_capacity!` raise. The Recording create gate and `/billing/usage` skip per-item limits. Optional `unit` is any non-blank string. `"bytes"` formats every aggregation as a size (`5 GB`, `Up to 50 MB`) on the plan card, the usage meter, the denial, and Gates. Any other unit, such as `"minutes"`, is kept as a label. Admin appends that label to the limit field. Omit `unit` and the card shows a plain number (`Up to 12`). `plan_line` still interpolates `%{quantity}` after byte formatting. Admin shows a B, KB, MB, or GB picker for a `"bytes"` limit and stores the integer byte count on the Product. A post of `limits[name]` with no unit still stores that integer.

`no_plan_limit` is optional on count and quantity too. It is a positive integer or nil. Limits without it keep none when there is no live plan. With it, `included` is that base, so `used`, `remaining`, `available?`, `over?`, `with_capacity!`, and `enforce!` honor it. A live plan's `limit_<name>` always wins. Blank or 0 on that plan still means none, with no fallback to the base. `/billing/usage` shows the meter for a no-plan workspace when that base, or recorded usage, is positive. A later downgrade under the base blocks new writes and deletes nothing. A workspace with no live plan never sees the words "this plan" on that alert or on `PlanLimitReached`.

Each limit can set `action` to `"upgrade"` or `"purchase"`. Omit it and the usage card stays text only. `upgrade` links to the plans page unless you set `action_url`. `purchase` needs `action_url`, a path or a callable. `action_label` replaces the button text (`Upgrade` or `Buy more`). `action_method` defaults to a link. `post`, `put`, `patch`, or `delete` submits a form. The button shows on a zero cap, and when the bar is warning or danger (80% or more). The usage card does not show a status alert. The bar carries that.

`display` on a limit or a meter is `"count"` or `"percent"`. Omit it and the line stays a count, such as `3 of 4`, with byte caps still printed as sizes. `"percent"` prints the share of the cap, such as `75%`. A zero cap still reads `None on plan`. An unlimited meter still reads `Unlimited`.

```ruby
RecordingStudioStripe.configure do |config|
  config.limits = {
    "press_kits" => {
      "label" => "Press kits",
      "recordable_type" => "PressKit",
      "aggregation" => "count",
      "subscription_type" => "studio",
      "icon" => "rectangle-stack",
      "plan_line" => "%{quantity} press kits"
    },
    "storage_bytes" => {
      "label" => "Storage",
      "aggregation" => "quantity",
      "unit" => "bytes",
      "subscription_type" => "studio",
      "no_plan_limit" => 1.gigabyte,
      "action" => "upgrade",
      "display" => "count"
    },
    "max_file_bytes" => {
      "label" => "Max file size",
      "aggregation" => "per_item",
      "unit" => "bytes",
      "subscription_type" => "studio",
      "plan_line" => "Up to %{quantity} per file",
      "no_plan_limit" => 10.megabytes
    }
  }
end

RecordingStudioStripe.register_limit_usage(:storage_bytes) do |root_recording|
  MyStorageGem.current_bytes_for(root_recording)
end

kits = account.billing.limit(:press_kits)
kits.included
kits.used
kits.remaining
kits.available?(1)
kits.over?

storage = account.billing.limit(:storage_bytes)
storage.with_capacity!(incoming_size) { MyStorageGem.store!(account, incoming_size) }

files = account.billing.limit(:max_file_bytes)
files.ceiling
files.enforce_item!(byte_size) if files.allows?(byte_size)

tokens = account.billing.line(:studio).meter(:ai_tokens)
tokens.spend(1) if tokens.available?(1)
```

Omit `subscription_type` and the gem uses a matching plan group name if one exists, otherwise the first group. Do not give a limit the same name as a plan group unless they are meant to share it. Dummy Starter includes 3 press kits, Pro includes 10, and Team includes 25. Plan cards list those caps, included usage, and ticked paywalls. A default card line uses the singular label when the quantity is 1. Hide, reorder, reword, or add a display-only line on the Product with `plan_card` metadata. Admin does the first three in one Card lines list. Each row names the cap, meter, paywall, or custom line above the field. That hash stays local. `title` is an optional customer-facing name. Blank uses the Stripe product name. `product.display_title` reads it. `subtitle` sits under that name. Staff edit both next to the Stripe name. The rest of the card controls sit under Pricing card. Custom lines are extra bullets on that card. Staff fill the blank row and save to add a line, or clear the text on a line and save to remove it. `product.card_subtitle` reads the line.

A plan can offer a trial. On Admin Trial, turn on Offer a trial, then set Trial days and Trial amount in cents, or call `AssignTrial`:

```ruby
RecordingStudioStripe::AssignTrial.call(product: pro, days: 14, unit_amount: 100)
pro.trial.offered? # true
pro.trial.checkout_label # "Try now"
pro.trial.duration_label # "14 day trial"
pro.trial.amount_label # "$1"
```

Checkout starts the real plan Price with Stripe `trial_period_days`. A one-time fee Price on the same Product (`kind=trial_fee`) is the charge now. 0 cents is a free trial on that same path. `Product#monthly_price` stays the paid monthly Price. Turning the switch off, or leaving days empty, clears the trial and deactivates fee Prices. A workspace that already has a live plan in that group still upgrades or downgrades. Dummy Pro is $1 for 14 days. On `/billing`, Trial uses the primary badge and the plan name is a FlatPack `h2`. The group name is muted text above the plan name. Trial and Current sit top-right. Relative timing sits in brackets after the price. `/plans` cards stay `h3`.

### Admin

Install Recording Studio Admin and Accessible. Include `RecordingStudioStripe::AdminSupport` on the admin root. Enable the `:stripe` section. Grant Accessible access on that root. Name that workspace on this gem. Mount Accessible under the admin path:

```ruby
RecordingStudioStripe.configure do |config|
  config.site_admin_recording = lambda {
    admin_root = AdminRoot.find_by(name: "Studio Admin")
    next unless admin_root

    RecordingStudio.root_recording_for(admin_root)
  }
end

mount RecordingStudioAccessible::Engine, at: "/admin/access"
recording_studio_admin_for :admin, at: "/admin", root_section: :stripe
```

`config.site_admin_recording` may be the root recording, the admin root recordable, or a callable that returns one of those. A zero-argument callable runs with `instance_exec` on the Stripe Admin controller (`self` is that controller), same as `config.current_actor`. A callable that takes `controller` or `controller:` receives the controller. `RecordingStudioStripe.site_admin_recording_for` is the public resolver. It looks the recordable up with `root_recording_for` and does not create a root. Create that root in seeds with `create_root_recording!`. Stripe Admin forms authorize against that workspace only. If the setting is missing or returns nothing, those forms respond 403. They do not pick the first `stripe_admin` row. User billing screens still use `config.current_root_recording`.

Catalogue screens need Accessible `:view` on that site-admin root. `:edit` includes `:view`. Products, Prices, and Cents per credit stay readable at `:view`. Creating or changing a Product or Price needs `:admin` on that same root. Link, sync, update, a trial, and any other non-GET on the product and price forms are writes. `:edit` can open the catalogue and cannot change what customers are charged. Link Stripe Product, Sync from Stripe, Edit, and the save buttons stay off the screen without `:admin`. In local mode the same screen says New Product and Add Price. A write without `:admin` is 403, “Staff only.”

When Stripe is connected, create the Product and its Prices in Stripe. Admin links an active Product that is not already in `recording_studio_stripe_products`. Kind is inferred from the active Prices: any recurring Price is a plan, including when that Product also has a one-time trial fee. One-time Prices only are an extra pack. With no active Prices, metadata `kind` is used when it is `plan` or `allowance`; otherwise the link is a plan. Callers can still pass `kind:`. The link form has two steps. First, pick the Stripe Product. The option shows the name, Plan or Extra pack, and how many active Prices it has. A plan’s second step is titled **Configure** that product and asks for plan group, paywalls, limits, trial, the pricing card, and **Show on plans page** (off by default). An extra pack’s second step is titled **Confirm** and skips those fields. Linking copies every Price and writes `kind`, `subscription_type`, `limit_*`, and `trial_*` onto the Stripe Product, merged with metadata that is already there. Sync from Stripe reads that Product and its Prices again. Paywalls, the pricing card, and `listed` stay local. A Stripe Product can be linked once. `stripe_id` is unique in the database.

A plan is **Public** when it is active in Stripe and `listed`. It is on `/plans`, and people can check out or switch to it. **Hidden** means active and not listed: off `/plans`, still for sale from a direct checkout or change-plan link. **Retired** means Stripe archived it (`active` false): off `/plans`, and new checkouts and switches onto it are refused. A workspace already on that plan keeps the paywalls, limits, and included usage. Cancel, resume, the portal, and a switch onto a public plan still work. `CreditRates.rate_for` still returns the cents per credit for that price. The staff cents-per-credit table only lists prices that are still for sale.

Site-wide Admin screens (`blast_radius :site`) use Accessible `admin_root_resolver`. `AdminSupport` sets that resolver only when the host has not. The callable is the same lookup as `site_admin_recording`, then the current access recording when that type has `:stripe_admin`. A host that already named an admin root keeps it. Point the mounted admin `access_recording_resolver` at `RecordingStudioAccessible.admin_root(context:)`.

Do not invent a second admin.

## Product and Price metadata

Plan Products:

```text
included_ai_tokens=10000000
reset_ai_tokens=month
included_api_calls=100000
reset_api_calls=month
```

Allowance Prices (one-time):

```text
kind=allowance on the Product
meter=ai_tokens
allowance=5000000
expiry_days=365
```

One Product per plan. Monthly and annual are Prices on that Product. Extra packs are a separate Product. `/plans` groups by Product, then by plan group when `config.subscription_types` is set. Admin Prices shows the Product name and filters by Product or interval.

Plan Products also store standing limits, count, quantity, or per item:

```text
limit_press_kits=3
limit_storage_bytes=5000000000
limit_max_file_bytes=2147483648
```

Set those in Admin on the Product, not on each Price. The field is a plain integer for each kind. A per-item value is the ceiling in the same unit you store (bytes, when `unit` is `"bytes"`). Admin Prices has Edit for included usage. Stripe still owns the amount.

## Downgrades

Each `config.subscription_types` entry takes an optional `downgrade_timing`.

- `at_period_end` is the default. A downgrade waits for the next renewal. A cancel keeps the plan until the period ends.
- `immediately` switches the Stripe Price on the current Subscription now. Stripe prorates a credit. A cancel ends that Subscription now.

Upgrades still charge the difference today. Unknown values raise `ArgumentError` when the host assigns `subscription_types`. Stripe remains the source of truth for the charge and for when the change is real.

The gem compares plans when a webhook moves the Subscription onto a different Product, or when Stripe ends it (`customer.subscription.updated` with status `canceled`, or `customer.subscription.deleted`, including after failed payments). The comparison uses the Product already stored locally, before that row is overwritten. A cancel compares with an empty plan. Paywalls on the old Product and not the new one are `paywalls_lost`. Count and quantity limits whose `limit_<name>` went down, or disappeared, are `limits_lowered`. Missing or 0 means none for those. A per-item limit uses the same rule as `LimitHandle#raw_ceiling`: a missing or blank `limit_<name>` is unlimited, not zero. A cap that becomes unlimited is not a loss. Unlimited that becomes a number is. On cancel, every kind compares with `no_plan_limit`. Nil there is unlimited for per-item, and none for count and quantity. The gem emits `plan_downgraded.recording_studio_stripe` only when something was lost or lowered. A higher Price that drops a count or quantity cap still emits, because the event is the loss. An upgrade or any other change that keeps every paywall and every limit emits nothing. Undoing a pending cancel or downgrade before it takes effect emits nothing.

`RecordingStudioStripe::DomainEvents::PLAN_DOWNGRADED` is that name. Schema version stays `1`. The row is written in the webhook transaction and published after commit. Delivery is at-least-once. The idempotency key is `plan_downgraded/` plus the Stripe event id, so a redelivery does not store a second row. `ProcessWebhook.replay` rebuilds that row from the webhook snapshot and does not call Stripe. A second replay does not notify again once the row is published.

The notification includes the usual `schema_version`, `id`, `occurred_at`, `subscription_id`, `customer_id`, and `root_recording_id`, plus:

- `subscription_type`
- `old_product_id` and `old_product_name` (local Product id and name)
- `new_product_id` and `new_product_name` (both nil when the plan was canceled)
- `paywalls_lost`
- `limits_lowered`, each with `name`, `from`, and `to`. For a per-item limit, nil means unlimited (`from: nil` is an uncapped plan that gained a ceiling). For a count or quantity limit, nil means the cap is gone (none). A set `no_plan_limit` is that `to` after a cancel
- `reason`, `downgrade` or `canceled`
- `timing`, `immediately` or `at_period_end` (`at_period_end` when a downgrade was already scheduled, or the cancel was already set for period end)
- `effective_at`, the Stripe event time in UTC

The payload has no Stripe SDK objects. `$0` invoices still do not emit `invoice_paid`.

```ruby
ActiveSupport::Notifications.subscribe("plan_downgraded.recording_studio_stripe") do |_name, _start, _finish, _id, payload|
  PlanCleanup.call(payload[:root_recording_id], payload[:paywalls_lost], payload[:limits_lowered])
end
```

Run the handler so a second delivery with the same `payload[:id]` does not do the work twice. The host decides what the loss means. This gem does not archive recordings or revoke anything else.

In local mode, an immediate downgrade or cancel updates the local Subscription directly and does not emit. There is no Stripe event to key.

## Webhooks

Point Stripe at `POST /webhooks/stripe`. Local mode is development or test with no Stripe secret key and no client. Unsigned JSON is accepted only in that mode, and only when `STRIPE_WEBHOOK_SECRET` is blank. Outside local mode, a missing webhook secret returns 503 before the body is parsed and stores nothing. A missing or invalid signature returns 400 when the secret is set. Production boots with no Stripe keys and logs one warning. It does not raise unless `config.require_secrets` is on. See [Running without keys](#running-without-keys). The gem then projects:

- `checkout.session.completed` and `checkout.session.async_payment_succeeded` for paid plans and extra packs
- `checkout.session.async_payment_failed` for an allowance Checkout that did not clear
- `charge.refunded`, `charge.dispute.created`, and `charge.dispute.closed` for an allowance pack
- `customer.subscription.*`
- `invoice.paid` and `invoice.payment_failed`
- `product.*` and `price.*` for Products and Prices that are already linked. `product.created`, `product.updated`, `price.created`, and `price.updated` do nothing when the Stripe Product is not in `recording_studio_stripe_products`. The response is still 200. A linked Product update keeps `listed`, paywalls, the pricing card, and trial keys that Stripe left off the payload.

`checkout.session.completed` does nothing until `payment_status` is `paid` or `no_payment_required`. A handler that cannot apply yet (Price or workspace missing) returns 503 and does not store the event, so Stripe retries. Checkout return still does not fulfil on its own. `/billing?checkout=ok` and `/billing?allowance=ok` tell people to refresh if Stripe is still writing. Choosing a plan in a group you already have opens a confirmation page, then upgrades or schedules a downgrade. It does not open a second Stripe Subscription. Stripe upgrades wait for the webhook before the local Price changes.

A paid allowance Checkout stores the Stripe PaymentIntent id on the purchase. `charge.refunded` finds that pack and takes credits back. A full refund, where `amount_refunded` has reached `amount`, clears every credit that has not been spent. A partial refund clears `floor(pack credits × amount_refunded / amount)` credits, rounded down to a whole credit. Stripe sends the cumulative `amount_refunded`. A repeat delivery uses that total, not the gap since the last event. Credits already spent stay spent. The purchase stores `credit_shortfall` for the part that could not be taken back. The meter does not go below zero.

`charge.dispute.created` freezes the pack. Frozen credits are not spendable. `charge.dispute.closed` with status `won` or `warning_closed` unfreezes it. Status `lost` clears the unused credits and records `credit_shortfall` for credits already spent. Handlers are safe to run twice.

`checkout.session.async_payment_failed` writes the allowance session as `failed` and does not add credits. Credits are granted only for `paid` or `no_payment_required`. A charge or dispute that does not match an allowance purchase is stored and ignored. The endpoint still returns 200.

Subscription refunds and disputes have no handler. A plan stays until Stripe cancels the Subscription. Turn on Stripe's settings to cancel a subscription when a payment fails and when a dispute is lost. This gem does not revoke a plan from `charge.refunded` or `charge.dispute.*`.

Webhook rows keep the event id, type, created time, object id, and livemode. They do not keep the full Stripe object. `invoice.paid` also keeps a small invoice snapshot: `amount_paid`, `currency`, `invoice_id`, `billing_reason`, the Stripe customer and subscription ids, each line's price id and amount (a line with no price id is kept), `lines_has_more`, and `trial_fee`. Subscription events keep `subscription_status`. When Stripe is configured, a paid checkout reads the Subscription and stores that price, status, and period. It also stores the Stripe event time. An older checkout does not overwrite a later subscription change. If that read fails, the webhook returns 503 and does not store the event. Local mode still uses the price on the checkout session. `customer.subscription.created` and `customer.subscription.updated` do the same read when Stripe is configured, and apply that price, status, and period instead of the event body. A failed read returns 503 and does not store the event. Local mode still uses the event body. `customer.subscription.deleted` stores the Stripe event time on the Subscription. A canceled Stripe subscription id stays canceled, so a later event for that same id does not make the row active. A delete that arrives before the local row is stored and does not create a row. The next created or updated event reads Stripe when Stripe is configured, and stores `canceled` when that Subscription is canceled. Stripe sends the first 10 invoice lines. `lines_has_more` means a later page was not in the webhook.

## Domain events

After the database commit, the gem emits `ActiveSupport::Notifications`. Other gems can subscribe. This gem does not depend on them.

| Name | When |
| --- | --- |
| `trial_started.recording_studio_stripe` | The local Subscription is first saved as `trialing`, or first changes to `trialing`. Once per Subscription. |
| `invoice_paid.recording_studio_stripe` | `invoice.paid` with `amount_paid` greater than 0 that is not a trial fee. Status does not matter: trialing, active, past_due, and canceled all emit. |
| `plan_downgraded.recording_studio_stripe` | A webhook applied a different Product, or ended the Subscription, and a paywall or limit was lost. See Downgrades. |

`RecordingStudioStripe::DomainEvents::TRIAL_STARTED`, `INVOICE_PAID`, and `PLAN_DOWNGRADED` are those names. `SCHEMA_VERSION` is `1`.

Every payload includes `schema_version`, `occurred_at`, `id` (this event's UUID), `subscription_id`, `customer_id`, and `root_recording_id`. Those ids are local UUIDs. Replay publishes the same row, so the UUIDs stay put.

`invoice_paid` also includes:

- `amount`, Stripe `amount_paid` in the smallest currency unit
- `currency`
- `invoice_id`, the Stripe invoice id (`in_...`). There is no local invoice row
- `billing_reason`, Stripe's reason (`subscription_create`, `subscription_cycle`, and the rest)
- `subscription_status`, the local status when the event was recorded. `canceled` is not a conversion signal
- `first_payment`

`amount_paid` of 0 is not a payment. That includes a free trial invoice and a 100% coupon. It does not emit `invoice_paid` and it does not count toward `first_payment`. `invoice.paid` still moves `past_due` back to `active`.

A trial-fee invoice has at least one line whose local Price metadata `kind` is `trial_fee` (any casing), and no other positive line. A line with a positive amount and no price id counts as another line, so the invoice is not a trial fee. A zero-amount plan line next to the fee still counts as a trial fee. The fee does not emit and does not count toward `first_payment`. Kind comparison is case-insensitive. A zero amount is skipped before Price ids are checked, so an unknown Price on a zero invoice does not retry and does not set `prices_pending`. A positive invoice for a local Subscription whose Price is not in the catalogue yet stays stored. `past_due` still becomes `active`. The snapshot sets `prices_pending: true` and no domain-event row is written yet. `publish_pending!` loads those stored `invoice.paid` webhooks in the order they arrived, recomputes `first_payment`, and emits each invoice once. A later invoice for the same Stripe subscription is stored as `prices_pending` while an older one is still waiting, so the older invoice stays `first_payment`. That wait is bounded. `config.prices_pending_alert_after` (default 1 day) reports a pending invoice whose Price is still missing, once, and stores `prices_pending_alerted_at` on the snapshot. A later missing Subscription is a separate report, stored as `missing_subscription_reported_at`. `config.prices_pending_max_hold` (default 3 days) stops an older pending invoice from holding later ones. After that, the later invoice can be `first_payment: true`, and the older invoice stays pending and replays with `first_payment: false` if its Price syncs. `PricesPending.release!(webhook)` clears the flag under a row lock, reports that release after commit, and does not emit. Replaying a released webhook whose Price is still missing marks it `prices_pending` again. One webhook that raises during the sweep is reported and the sweep continues. Replay of one webhook does the same. A second sweep finds `prices_pending` clear and does not emit again. An invoice with no Stripe subscription id is stored and returns 200. It does not emit. An invoice whose Stripe subscription id is not in this app yet returns 503 so Stripe retries. That 503 is an ordering race: the gem logs a warning. `Rails.error.report` is for a deferred webhook that is not one of those races, and for a subscriber that raises.

`first_payment` is true when `billing_reason` is `subscription_create`, the amount is positive, the invoice is not a trial fee, and this local Subscription has no `invoice_paid` row yet. If that create invoice was a fee or zero, the next positive invoice is `first_payment` only when `metadata["payments_tracked"]` is set and no earlier `invoice_paid` row exists. Every Subscription created by this version sets that flag. The 0.13.0 migration also sets it on Subscriptions that are already `trialing` or `incomplete`, so a trial that converts to paid can still be the first payment. The migration does not set the flag for `incomplete_expired`, `active`, `past_due`, `unpaid`, `paused`, or `canceled`, so the next invoice on those rows is `first_payment: false`. That includes a `past_due`, `unpaid`, or `paused` Subscription that has never paid. That is any later invoice, not only a renewal. Two invoices for one Subscription are decided in arrival order under a row lock, not by Stripe's invoice time. Applying a new Stripe Subscription onto an existing local row does not start `first_payment` over once an `invoice_paid` row exists for that local id. A refund does not clear `first_payment` and does not emit another event. Rebuilding a missing row computes `first_payment` again. A row that is already stored keeps the value it was saved with.

Delivery is at-least-once. The row takes a lease (`publish_claimed_at`) before the notification. `published_at` is set only after the notification returns. A crash during the notification leaves the lease, and the sweep retries it after the lease expires. The lease defaults to 5 minutes (`config.domain_event_publish_lease`). Set it longer than the slowest synchronous subscriber chain, so a slow subscriber does not lose the lease to the sweep. The claim is a `publish_claim_token`. A late release or finish from an expired publisher does not clear the publisher that holds the token now. A subscriber that raises is reported with `Rails.error.report(handled: true)`, the lease is cleared, `publish_attempts` goes up by one, and that count is in the report context. There is no retry cap. The webhook still returns 200. Dedupe on `payload[:id]`. Schedule `RecordingStudioStripe::DomainEvents.publish_pending!(older_than:)`, the rake task `recording_studio_stripe:publish_pending_domain_events` (`OLDER_THAN_SECONDS`, default 300), or `PublishPendingDomainEventsJob`. The host should run that sweep. A fresh lease is left alone until it expires.

`occurred_at` is the Stripe event `created` time when the event came from a webhook. A local trial uses the time the Subscription was saved.

Replay with `RecordingStudioStripe::ProcessWebhook.replay(webhook_event)`. The notification waits until every open joinable transaction has committed (`ActiveRecord.after_all_transactions_commit`). The domain event row is written in the same transaction as the webhook. Replay reads the snapshot on the webhook row and does not call Stripe. A second replay, or a second delivery of the same Stripe event id, does not emit again. Webhook rows stored before this snapshot have nothing to rebuild. Saving a Subscription before the domain-events table exists does not raise. Invoice events for a host that has not migrated are dropped. Replay the stored webhook after migrating to rebuild one. A negative `table_exists?` answer is cached on the connection until the process restarts.

`invoice.paid` still moves `past_due` back to `active`, including when the invoice is a trial fee or zero.

Set `config.automatic_tax = true` only after Stripe Tax is on in the Dashboard. Checkout then also sends `customer_update: { address: "auto" }`. Promotion codes are on by default.

Hosts that do not use `current_user` should set `config.current_actor`. Hosts that do not use `current_root_recording` should set `config.current_root_recording`. Hosts that mount Stripe Admin forms must set `config.site_admin_recording`. `draw_recording_studio_stripe at:` overwrites `config.mount_path`. Billing screens use Accessible `ControllerAuth` for actor and root; grant `:view` / `:admin` on the workspace root. Catalogue reads on the site-admin root need `:view`. Catalogue writes need `:admin` there. Accessible is required. Missing Accessible forbids billing money actions and Stripe Admin forms, and hides Manage billing on Stripe.

Recording Studio core still swallows `before_record` errors. Standing caps gate on `Recording` `before_create`, restore, and move until core can deny `record!` itself.

## Translating interface text

Customer billing and staff Admin form copy live under `recording_studio.stripe.*` (Admin forms under `admin`). This gem ships English only, in `config/locales/en.yml`. The host lists languages and supplies the translations. Put a host file at `config/locales/fr.yml` (or Japanese, or whatever you offer) with the same nested keys. Host files load after the engine, so they override English too. This gem never shipped a top-level `recording_studio_stripe.*` locale namespace.

```erb
<%= t("recording_studio.stripe.plans.title") %>
```

```yaml
fr:
  recording_studio:
    stripe:
      plans:
        title: "Tarifs"
```

Do not translate Stripe catalog data: Product names, Price amounts, staff-written display titles and card subtitles, `plan_line` templates, paywall labels, and extra card lines stay as stored. Buttons, titles, flashes, empty states, and other chrome follow I18n.

`PlansComponent` and `UsageComponent` still take `title:` and `subtitle:`. A passed string (including `nil`) wins over the translation. Leave those props unset to follow the locale. An unset `PlansComponent` subtitle uses `plans.subtitle_single_interval` when fewer than two intervals are on offer.

Add [Recording Studio Internationalization](https://github.com/bowerbird-app/RecordingStudio_Internationalization) on the host when you want a language selector. This gem does not declare the host's languages.

Staff Admin form views, flashes, and resolvable Admin Definitions chrome (titles, buttons, link text, widget titles/info) use `recording_studio.stripe.admin.*`. Admin screen/section subtitles, table column headers, and cell values stay English literals (Admin search reads subtitle raw).

## Dummy

`test/dummy` is a host, not the product. Sign in at `/users/sign_in` with `admin@admin.com` / `Password`. Open `/plans` and `/pricing` for the centered plan cards. Dummy seeds Studio (Starter, Pro, Team) and Inbox (Inbox, Inbox Plus, Inbox Pro) so one workspace can hold two live plans. Pro offers a $1, 14-day trial. Cards sort cheapest first and list caps, included usage, and ticked features. Home is the workspace. `/billing` is the plan and Stripe portal. See usage appears after a live plan has recorded cap or meter use. `/billing/usage` shows the press kit cap with meters as full-width rows. `/press_kits` is where you add them; Starter caps them at 3. Admin is `/admin`.

Dummy offers English and French. French keys live in `test/dummy/config/locales/fr.yml`. The engine does not ship French. Customer pages use Recording Studio's default layout and do not add a language selector to the top nav.

Dummy credentials (`test/dummy/config/credentials.yml.enc`) are encrypted with the shared RecordingStudio_* development master key. Set `RAILS_MASTER_KEY` or put that key in `test/dummy/config/master.key` (gitignored). Keep the encrypted file; do not generate a per-repo dummy key. Stripe keys come from `STRIPE_SECRET_KEY` / `STRIPE_PUBLISHABLE_KEY` / `STRIPE_WEBHOOK_SECRET` first, then Rails credentials `stripe.secret_key`, `stripe.publishable_key`, and `stripe.webhook_secret` when those ENV values are blank. Dummy tests clear the keys after boot so local mode stays available.
