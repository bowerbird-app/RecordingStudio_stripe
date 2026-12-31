# Migration Notes

## Current Requirements

- Ruby 3.3 or newer
- Rails 8.1 or newer
- Recording Studio `>= 7.0, < 8.0` (gemspec). Development and dummy pin GitHub tag `v7.17.0` (`~> 7.17`)
- Accessible `>= 0.43.1, < 1.0` (GitHub tag `v0.71.0`, `~> 0.71`)
- Metrics GitHub tag `v0.12.0` (`~> 0.12`, `require: false`)
- Trashable GitHub tag `v1.3.4` (`~> 1.3`, `require: false`)
- `view_component` `>= 4.14, < 5` (this repo locks `4.19.0`)
- FlatPack `>= 0.2.1` (admin product icon picker). This repo pins GitHub tag `v0.5.42` (`~> 0.5`). UsageMeter `limit: 0` and Button form submit still need `0.1.360` or newer, which `0.5.42` includes
- Dummy also pins Admin `v2.34.1` (`~> 2.34`), Logs `v0.9.0` (`~> 0.9`), Cache `v0.11.0` (`~> 0.11`), Internationalization `v0.4.0` (`~> 0.4`), Root Switchable `v0.22.1` (`~> 0.22`), and Orderable `v0.12.4` (`~> 0.12`, required by Admin)

## 0.40.0

`0.40.0` does not add a Stripe migration. Gemspec floors stay the same. Development and dummy git pins move to Recording Studio `v7.17.0`, Accessible `v0.71.0`, Metrics `v0.12.0`, Trashable `v1.3.4`, and FlatPack `v0.5.42`. The dummy also pins Admin `v2.34.1`, Logs `v0.9.0`, Cache `v0.11.0`, Root Switchable `v0.22.1`, Internationalization `v0.4.0`, and Orderable `v0.12.4` (required by Admin). Dummy Admin home follows Admin `2.33`: Orderable and Trashable columns, `AdminHomeWidget`, and Stripe Admin screens at `/admin/sections/stripe`. Drop `root_section:` from `recording_studio_admin_for`. `view_component` stays `4.19.0`.

## 0.39.6

`0.39.6` does not add a Stripe migration. `/plans` reads optional `config.plans_title` and `config.plans_subtitle`. Nil keeps the locale. An empty subtitle hides that line. When the default subtitle is in use and the displayed plans offer fewer than two intervals, the page uses `plans.subtitle_single_interval`. The interval pill bar stays off until a group offers two or more intervals. Direct `PlansComponent` `title:` and `subtitle:` callers keep `Copy::UNSET`, `nil`, and explicit strings.

## 0.39.5

`0.39.5` does not add a Stripe migration. Admin plan Trial hides Trial days and Trial amount in cents behind an Offer a trial switch. The switch is off when the plan has no trial. Saving with the switch off posts empty `trial_days` and `trial_unit_amount`, which still clears the trial. Hosts that overrode `_trial` should add that switch. Reload JavaScript so the trial offer controller loads. Default plan card lines now say `1 press kit` and `3 press kits` when the host omits `plan_line`. Custom `plan_line` text is unchanged.

## 0.39.4

`0.39.4` does not add a Stripe migration. Admin Product edit puts Save above the form, and above the tabs on a plan. Save starts as FlatPack's default button and switches to primary when a field or Card line order differs from the saved Product. Restoring the saved values returns Save to default. Hosts that overrode that form should pick up the same Save placement and FlatPack `flat-pack--unsaved-changes`. Field names, routes, and controller params are unchanged. Reload JavaScript so the Card line reorder controller loads.

## 0.39.3

`0.39.3` does not add a Stripe migration. Admin plan Product Display and the new plan Pricing card edit card lines in one Card lines list. Each row shows the source name above the field, then reorders, hides, or rewords that line. `plan_card` metadata gains an optional `labels` hash of line key to custom text. Saved cards without it read as before. The form posts `plan_card[order][]` in list order. The old newline `plan_card[order]` text is still accepted and stored as the same `order` array.

Hosts that overrode Admin `_plan_card` should switch to the list. Its fields are `plan_card[order][]`, `plan_card[hide][]`, and `plan_card[labels][<key>]`. Locale keys `plan_card.hide_heading`, `hide_tooltip`, `hide_aria`, `custom_order`, and `custom_order_help` are gone. Use `lines_heading`, `lines_tooltip`, `lines_aria`, `move_line`, `hide_line`, `hide_line_aria`, `custom_line`, and `custom_line_numbered`.

## 0.39.2

`0.39.2` does not add a Stripe migration. Admin plan Product Display shows a live pricing card preview. Unsaved Name, Features, Trial, and Display fields refresh that card through a Turbo Frame. Preview does not save the Product or call Stripe. Field names, routes, and controller params are unchanged.

## 0.39.1

`0.39.1` does not add a Stripe migration. Admin plan Product edit uses four FlatPack tabs in one Save form: Name, Features, Trial, and Display. Pack Product edit stays the short form. Sync from Stripe is a POST in the top nav when Stripe is linked and catalogue writes are allowed. Field names, routes, and controller params are unchanged.

## 0.39.0

Recurring meter allowances move from the Price to the Product. Set `included_<meter>` and `reset_<meter>` (`week`, `month`, or `year`) on each plan Product. Blank `reset_<meter>` with a positive include defaults to `month`. Monthly and yearly Prices on that Product share the include. Unused included amounts do not roll into the next reset window.

`config.meters` starts empty. Declare only the meters this host uses. The old `ai_tokens` and `api_calls` defaults are gone.

One-off packs stay on the Price. Set optional `expiry_days` (default 365). Copy the new migration and run it:

```text
20261222120000_add_expiry_and_usage_to_recording_studio_stripe_allowance_purchases
```

That adds `expires_at` and `used_quantity` on `recording_studio_stripe_allowance_purchases`. Existing packs get `expires_at` of `purchased_at` plus 365 days. `spend` burns the current window’s included amount first, then unexpired packs oldest `expires_at` first.

## 0.38.1

`0.38.1` does not add a Stripe migration. Customer `/plans`, `/billing`, `/billing/usage`, and not-configured pages no longer draw a hard-coded close control. Change plan and cancel still go back. Admin Pricing card extra bullets are Custom lines. Fill the blank row and save to add a line. Clear the text on a line and save to remove it. Field names stay `plan_card[extras]`.

## 0.38.0

`0.38.0` does not add a Stripe migration. The admin product form picks the extra-line icon with `FlatPack::IconPicker`. Install FlatPack `0.2.1` or newer. FlatPack `0.1.x` no longer satisfies the gemspec. Reload Flatpack CSS and JavaScript so `flat-pack--icon-picker` loads. An importmap that pins Flatpack controllers with `pin_all_from` picks up the new file. An esbuild host that copied the register list adds `icon_picker_controller` and registers `flat-pack--icon-picker`.

## 0.37.0

`0.37.0` does not add a migration. A limit `unit` can be any non-blank string. `"bytes"` still prints human sizes. Any other unit is a label, such as `minutes`. Admin shows that label on the limit field. When the unit is `"bytes"`, Admin shows a number and a B, KB, MB, or GB picker (1024-based). The Product still stores `limit_<name>` as an integer byte count. A caller that posts `limits[name]` with no `limit_units[name]` still stores that integer as bytes.

`config.meters` may include `unit`. `RecordingStudioStripe::Meter#unit` reads it from configuration. Admin price and complimentary-plan forms append the unit to the included-amount label when it is present.

## 0.36.1

`0.36.1` does not add a migration. Stripe keys still come from `STRIPE_SECRET_KEY`, `STRIPE_PUBLISHABLE_KEY`, and `STRIPE_WEBHOOK_SECRET` when those ENV values are present. A blank or whitespace-only ENV value falls through to Rails credentials `stripe.secret_key`, `stripe.publishable_key`, and `stripe.webhook_secret`. Missing or undecryptable credentials leave the key unset, so boot, `db:prepare`, and asset builds still run.

If `config/initializers/recording_studio_stripe.rb` still assigns those keys from ENV only, remove those three lines. An ENV-only assignment overwrites the credentials fallback. Explicit `config.secret_key`, `config.publishable_key`, and `config.webhook_secret` assignment still works when a host needs a different value.

## 0.36.0

`0.36.0` adds complimentary plans. They are local Products and Subscriptions. Stripe is not called to create, grant, revoke, or bill them.

Copy the migration and run it:

```bash
bin/rails generate recording_studio_stripe:migrations
bin/rails db:migrate
```

The migration makes `stripe_id` nullable on `recording_studio_stripe_products`, `recording_studio_stripe_prices`, and `recording_studio_stripe_subscriptions`. PostgreSQL unique indexes still allow many nulls. It makes `customer_id` nullable on subscriptions. It adds `complimentary` (`boolean`, default false, null false) on products and subscriptions.

A complimentary plan is `complimentary: true`, `kind: plan`, `active: true`, `listed: false`, and `stripe_id: nil`, with one $0 monthly Price (`stripe_id: nil`). Staff grant it from Admin. It stays active until revoked. A live paid subscription in that plan group blocks the grant. Checkout of a paid plan cancels the complimentary row when the paid subscription becomes active, inside the same transaction, so the one-live-subscription index does not collide.

`stripe_id` stays required when `complimentary` is false. `customer` stays required on a paid subscription.

## 0.35.0

`0.35.0` adds `listed` on `recording_studio_stripe_products` (`boolean`, default `false`, null false). Copy the migration and run it:

```bash
bin/rails generate recording_studio_stripe:migrations
bin/rails db:migrate
```

The migration sets `listed` true for rows that are already `kind = 'plan'` and `active`. Those plans stay on `/plans`. New links default to hidden until staff check **Show on plans page**. `stripe_id` stays unique. A Stripe Product cannot be linked twice.

When Stripe is connected, create Products and Prices in Stripe, then link the Product in Admin. Kind is inferred from the active Prices (recurring is a plan, one-time only is an extra pack). The link form picks the Product, then titles the next step Configure for a plan and Confirm for an extra pack. Plan fields appear only for a plan. Sync from Stripe updates the linked Product and its Prices. Webhooks for `product.created`, `product.updated`, `price.created`, and `price.updated` skip a Stripe Product that is not already linked. They still return 200. A linked update keeps `listed`, paywalls, the pricing card (including a local display title), and trial keys Stripe did not send. Staff set that title on the plan. Blank uses the Stripe product name. `product.display_title` is what customers see.

Local mode (development or test, no Stripe key and no client) still creates Products and Prices from Admin.

A retired plan (`active` false) is off `/plans` and cannot be bought or switched to. Subscribers already on it keep features, limits, included usage, and `CreditRates.rate_for`. They can cancel, resume, and switch to a public plan.

## 0.34.0

`0.34.0` does not add a Stripe migration. Hosts MUST run the Recording Studio 7.4, 7.5, and 7.7 migrations if they have not. Copy them from Recording Studio, then migrate:

```bash
bin/rails generate recording_studio:migrations
bin/rails db:migrate
```

- 7.4: `20261116230000_add_recording_studio_recordings_root_type_creation_index`
- 7.5: `20261117120000_enforce_recording_studio_recording_root_invariant`
- 7.7: `20261117200000_replace_recording_studio_recordings_root_index`

The dummy app does not add those three migrations.

flat_pack 0.2.0 is supported; hosts moving to 0.2 must remove the manual `flat_pack/heroicons` importmap pin and any `flat-pack--icon` controller registration. The gemspec floor stays `>= 0.1.360`, so a host can stay on FlatPack `0.1.x`.

Recording Studio 7.8 renders the default-layout backdrop with `image_tag` in `app/views/recording_studio/shared/_default_layout.html.erb` (`decoding="async"`, `fetchpriority="low"`, no `loading`). FlatPack's page layout only wraps that tag.

## Recording Studio 7.7

`0.33.1` does not add a Stripe migration. Hosts that install Recording Studio `v7.7.1` MUST run the Recording Studio 7.4, 7.5, and 7.7 migrations. Copy them from Recording Studio, then migrate:

```bash
bin/rails generate recording_studio:migrations
bin/rails db:migrate
```

- 7.4: `20261116230000_add_recording_studio_recordings_root_type_creation_index`
- 7.5: `20261117120000_enforce_recording_studio_recording_root_invariant`
- 7.7: `20261117200000_replace_recording_studio_recordings_root_index`

The dummy app does not add those three migrations. Add Accessible access-request migrations or Trashable `purge_at` on a host only when that host uses those tables.

## Public plans

`0.33.0` does not add a migration. `config.public_plans` defaults to false, so `/plans` still requires a signed-in actor and a billing root. Set `config.public_plans = true` and `config.public_plans_signup_path` to a host path such as `"/users/sign_up"`, or to a zero-argument callable. The callable runs with `instance_exec` on the plans controller. A visit with no actor, or with an actor and no billing root, renders the plans page for guests. Each card's button is Sign up, linked to that path, with no plan and no `return_to`. Guest HTML does not include a subscription, a checkout form, a portal form, a Stripe price id, or a customer id. A signed-in visit that has a billing root still loads that workspace's subscription and checkout. Checkout and the portal stay signed in.

## Allowance refunds and disputes

`0.32.0` adds columns on `recording_studio_stripe_allowance_purchases`: `stripe_payment_intent_id`, `status` (`active` or `failed`), `credits_frozen`, `credits_revoked`, `credit_shortfall`, and `refunded_amount`. Copy the migration and run it:

```bash
bin/rails generate recording_studio_stripe:migrations
bin/rails db:migrate
```

Checkout stores the PaymentIntent id. `charge.refunded` revokes unused credits on that pack. A partial refund uses the cumulative `amount_refunded` divided by the charge `amount`, rounded down to whole credits. A repeat event does not revoke twice. `charge.dispute.created` freezes the pack so those credits cannot be spent. `charge.dispute.closed` unfreezes it when the status is `won` or `warning_closed`, and revokes unused credits when the status is `lost`. Used credits that cannot be revoked stay on the meter and are stored as `credit_shortfall`. The balance does not go below zero. `checkout.session.async_payment_failed` stores a failed allowance purchase and grants nothing.

Charges that are not allowance purchases are stored and ignored. Subscription refunds and disputes are not applied here. Use Stripe's cancel-on-failure and dispute settings so a lost dispute or a failed renewal cancels the Subscription.

## Canceled subscriptions

`0.31.0` does not add a migration. When Stripe is configured, `customer.subscription.created` and `customer.subscription.updated` read the Subscription and apply that price, status, and period. A failed read returns 503 and does not store the event, so Stripe retries. Local mode still uses the event body. `customer.subscription.deleted` stores the Stripe event time on the Subscription. A canceled Stripe subscription id stays canceled. A later event for that same id does not make the row active. A different Stripe subscription id still creates a new row. A delete that arrives before the local row is stored and does not create a row. The next created or updated event, when Stripe is configured, reads Stripe and stores `canceled` when that Subscription is canceled.

## Optional Stripe keys

`0.30.0` does not add a migration. The app boots, migrates, and builds assets with no `STRIPE_*` variables. Outside local mode, one warning names each missing variable. `/webhooks/stripe` returns 503 until `STRIPE_WEBHOOK_SECRET` is set, and stores nothing. Checkout and the portal return 503 until `STRIPE_SECRET_KEY` or a client is set. Set `config.require_secrets` or `RECORDING_STUDIO_STRIPE_REQUIRE_SECRETS=1` to raise `MissingWebhookSecret` or `MissingStripeKey` on a production boot. Asset tasks and `tailwindcss:build` / `tailwindcss:watch` still skip that raise.

## Checkout webhooks

`0.29.1` does not add a migration. Bump the gem pin. There is no host config change. When Stripe is configured, checkout stores the price, status, and period from the Subscription, and it stores the event time. An older checkout does not replace a later subscription change. A failed Subscription read returns 503 so Stripe retries. Local mode still uses the price on the checkout session.

## Roots

`0.29.0` follows Recording Studio 7. `root_recording_for` only finds a root. `Billing.for`, which `Billable#billing` calls, uses `create_root_recording!`. The first call creates the workspace root and one `created` event when `config.actor` (or an explicit actor) is present and `authorize_write` allows `root_recording: nil`. A later call returns that root and does not append another event. `config.site_admin_recording` stays a lookup. A missing admin root is nil.

Seeds that used to create a root by looking it up call `create_root_recording!` with an actor. Dummy `authorize_write` allows a persisted user when `root_recording` is nil, then keeps the Accessible role check for later writes.

Admin `2.15.0` removed `site_admin_recording_resolver`. `AdminSupport` sets Accessible `admin_root_resolver` with `||=`. The dummy sets that resolver to the Studio Admin root and points Admin `access_recording_resolver` at `RecordingStudioAccessible.admin_root`.

Development pins: Trashable `v0.16.1` (`require: false`), Admin `v2.16.0`, Root Switchable `v0.15.1`, Internationalization `v0.2.3`. Logs stay `v0.7.4`. Metrics stay `v0.8.0`. Cache stays `v0.6.3`. No Stripe migration. No webhook change.

## Kept recordings

`0.28.0` counts live rows with `Recording.kept`. It no longer writes `where(trashed_at: nil)` or checks that the `trashed_at` column exists. Core `6.14.0` applies whatever filters an addon has registered. With none registered, `kept` returns every recording.

Trashable is not a gemspec dependency. Development and the dummy pin GitHub tag `v0.16.0` (`require: false`). Accessible `0.42.0` requires Trashable `~> 0.10`, `>= 0.16.0` and loads its query entry, which registers the kept filter. That release no longer calls `recording_studio_trashable_kept_sql`. Hosts that count inventory need Trashable `0.16.0` so trashed rows stay out of the count.

Copy core migration `20261114090000_add_root_recording_id_to_recording_studio_events` before writing events on Recording Studio `6.9.0` or newer. The dummy app includes that copy. No Stripe migration. No webhook change.

## No-plan base and byte sizes

`0.27.0` renames `no_plan_ceiling` to `no_plan_limit`. There is no alias. Set it on a count, quantity, or per-item limit when a workspace with no live plan should keep a base. Omit it and that case stays none (nil ceiling for per-item). A live plan's `limit_<name>` wins, including a blank or 0, which means none. Cancel compares every kind with `no_plan_limit`. A lower base is a lowered limit. Nothing is deleted. New writes stay blocked, and `/billing/usage` shows the meter over the base. `unit: "bytes"` prints human sizes for every aggregation. The Admin field stays a raw integer.

A limit may set `action` to `upgrade` or `purchase`. `upgrade` links to the plans page. `purchase` needs `action_url` (a path or a callable). `action_label` replaces the button text. Leave `action_method` off for a link. `post`, `put`, `patch`, or `delete` submits a form. The button appears on a zero cap, and when the usage bar is warning or danger (80% or more). Omit `action` and the card stays text only. The usage card does not show a status alert. The billing plan card still does. A zero cap uses UsageMeter `limit: 0` ("None on plan"). Copy for a workspace with no live plan does not say "this plan". Set `display` to `count` (the default) or `percent` on a limit or a meter. Percent reads `75%`. Count stays `3 of 4`, and byte caps stay sizes. Hosts need Flatpack `0.1.360` or newer.

No database migration. No webhook change.

## Usage meters

`0.26.0` draws meter and limit cards with `FlatPack::Billing::UsageMeter`. The bar warns at 80% and turns danger at the cap. A zero cap is a muted line, because UsageMeter rejects a max of 0. A nil cap is Unlimited, with no bar. Count and quantity caps still use 0 for none. A meter that mixes included usage and extra packs puts that split in the meter's description. The percent label, the `used/included` line, and the Breakdown dropdown are gone. The status alert is unchanged: over the cap, and within 15% of the included amount. `AllowanceCardComponent` is still the pack checkout button. No database migration. No webhook change. Hosts need Flatpack `0.1.356` or newer.
- Trashable GitHub tag `v0.16.1` (`require: false`)
- Admin dummy tag `v2.16.0` and Logs dummy tag `v0.7.4`
- Root Switchable GitHub tag `v0.15.1`
- Metrics dummy tag `v0.8.0`
- Cache dummy tag `v0.6.3`
- Internationalization dummy tag `v0.2.3`
- Public RubyGems and GitHub access for dependency installation

## Downgrade timing

`0.23.0` adds optional `downgrade_timing` on each `config.subscription_types` entry. Omit it, or set `at_period_end`, and downgrades still wait for renewal and cancels still wait for period end. Set `immediately` to switch the Stripe Price now (proration credit) and to end a cancel now. Unknown values raise when the initializer assigns `subscription_types`.

No database migration. Webhook projection now also emits `plan_downgraded.recording_studio_stripe` when a change that has taken effect drops a paywall or lowers a limit, including a cancel and a Subscription Stripe ends after failed payments. A per-item `limit_<name>` that is missing or blank is unlimited, same as `LimitHandle#raw_ceiling`. Cancel compares every kind with `no_plan_limit` (nil is unlimited for per-item, and none for count and quantity). A live plan still treats a missing or 0 count or quantity key as none. In the payload, `from: nil` on a per-item row means the old plan was unlimited. Subscribe if another gem should clean up. Handlers must be safe to run twice. Dedupe on `payload[:id]`. `trial_started` and `invoice_paid` are unchanged. A `$0` invoice still does not emit `invoice_paid`.

## Whole-credit usage

`0.22.0` adds a nullable `breakdown` jsonb column on `recording_studio_stripe_usage_entries`. Copy the migration and run it:

```bash
bin/rails generate recording_studio_stripe:migrations
bin/rails db:migrate
```

Existing `spend_usage` rows stay valid. They still store `usage_key`, `source_quantity`, and `credit_rate` together. `record_credits` rows store `usage_key` and `breakdown` on the `credits` meter and leave the rate columns empty. No webhook change. Hosts that do not call `record_credits` see the same spend behavior, plus the new column.

## Per-item ceilings

`aggregation: "per_item"` is optional. Leave it unset and count limits, quantity limits, plan cards, usage, and the Recording create gate stay as they are. No database migration. No webhook change.

Configure it on `config.limits`. The plan number stays Product metadata `limit_<name>`. `LimitHandle#ceiling` is that number while the workspace has a live plan in the limit's subscription type (`active`, `trialing`, or `past_due`). A live plan that omits the key leaves `ceiling` nil. nil means the consumer gem applies its own max and this gem does not add one.

A workspace with no live plan, including a canceled plan, receives `no_plan_limit` when that positive integer is set. Omit `no_plan_limit` and a plan-less workspace also has a nil ceiling. Call `enforce_item!`. The HTML redirect and JSON `403` `plan_limit_reached` response are the same as the other limits.

## Layout

`RecordingStudioStripe.configuration.layout` is the engine layout setting.

- `nil` uses `RecordingStudio.configuration.layout`, then `"recording_studio/default_layout"`
- A String is that layout name
- `false` renders with no layout
- A callable takes `controller:` and returns a String, `nil`, or `false`

Engine controllers call `recording_studio_layout { RecordingStudioStripe.configuration.layout }`. Do not set `layout "recording_studio/default_layout"` and do not include `RecordingStudio::UsesDefaultLayout`.

`PlansComponent` takes `density:` (`:auto`, `:cards`, or `:rows`). The default `:auto` is a compact row below `md` and the four-row subgrid card from `md`. `:cards` keeps the tall card at every width. `:rows` keeps the compact row at every width. `PlanCardComponent` defaults to `:cards`. Checkout on a plan card is one `form_with` around a single Flatpack submit button. Desktop amounts sit on one baseline. Extra trial padding sits above the amount. On a phone the trial badge sits after the plan name. `config.layout` does not set density. Anything else raises `ArgumentError`. No database migration. No webhook change.

`CurrentPlanComponent` on `/billing` paints Trial with FlatPack badge `style: :primary` and the plan name with `PageTitle` `variant: :h2`. Current stays `style: :success`. The group name is muted `--text-xs` text above the plan name when more than one subscription type is configured. Status badges sit top-right. Relative timing from `current_period_end` sits in brackets after the price ("$29/month (Trial ends in 2 days)", "$29/month (Renews in 21 days)", or today). `/plans` cards stay `h3`. `stripe_card_stack` lays those card bodies out with FlatPack `Collection` (`as: :list`, `layout: :stack`, `gap: :md`). Admin pricing-card headings use `SectionTitle`. `density: :rows` What’s included is FlatPack `Collapse` (`open: false`, `border: false`). `density: :auto` still uses a native `details` sibling of the feature list.

Page titles use `content_for :title` and `content_for :subtitle`. Change plan and cancel keep a `flat_pack_page_nav` back button. `/plans`, `/billing`, `/billing/usage`, and the not-configured page do not draw a top-nav close control. The right side of the top nav uses `register_page_nav` or `content_for :page_nav_right`. `/plans` centers its title and subtitle in `PlansComponent` and does not set `content_for :title`. Those headings, and each group heading, use `fp-on-backdrop`. That class changes text only when the layout has a background image. Plan cards are outside it. Interval pills use `track: true` and `style: :primary`, and set the pill list background token to the surface background. The track class includes `mb-4`, so the switch stays clear of the plan cards. The page title uses `size: :display`. Each group title on a multi-group page has a divider above it. Over a layout photo the rule uses `--backdrop-muted-content-color`. Without a photo it keeps the surface border.

`recording_studio_background_image(url)` writes `content_for :background_image`. Recording Studio's default layout renders that URL with `image_tag` (`alt=""`, `decoding="async"`, `fetchpriority="low"`) inside the `FlatPack::PageLayout` background slot. It does not set `loading`. A blank URL leaves the page unchanged. `/plans` passes `config.plans_background_image`. That setting defaults to nil. `recording_studio_page_width(:wide)` writes `content_for :page_width`. Allowed values are `:narrow`, `:default`, `:wide`, and `:full`. A blank value stays `:default`. A host layout that replaces the default reads both slots.

## Verification

Install both bundles and run the complete gem and dummy app test path:

```bash
bundle install
BUNDLE_GEMFILE=test/dummy/Gemfile bundle install
bundle exec rake test:all
bundle exec rake recording_studio:check_layouts
```

Run the dummy app from its directory for browser verification:

```bash
cd test/dummy
bin/dev
```

Use the [FlatPack repository](https://github.com/bowerbird-app/flatpack) and the live FlatPack demo linked from the top-level README for current component documentation.
