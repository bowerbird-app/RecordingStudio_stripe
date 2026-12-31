# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.40.0] - 2026-12-31

### Changed
- Development and dummy git pins move to the current Recording Studio and FlatPack tags. Runtime gemspec floors stay the same: `recording_studio` `>= 7.0, < 8.0`, Accessible `>= 0.43.1, < 1.0`, and `flat_pack` `>= 0.2.1`. Hosts that copy this repo's pins should move with them.
- Root and dummy: Recording Studio `v7.8.0` (`~> 7.8`) to `v7.17.0` (`~> 7.17`); Accessible `v0.56.0` (`~> 0.56`) to `v0.71.0` (`~> 0.71`); Metrics `v0.10.0` (`~> 0.10`) to `v0.12.0` (`~> 0.12`); Trashable `v1.2.3` (`~> 1.2`) to `v1.3.4` (`~> 1.3`); FlatPack `v0.2.1` (`~> 0.2`) to `v0.5.42` (`~> 0.5`).
- Dummy also: Admin `v2.19.1` (`~> 2.19`) to `v2.34.1` (`~> 2.34`); Logs `v0.8.2` (`~> 0.8`) to `v0.9.0` (`~> 0.9`); Cache `v0.8.0` (`~> 0.8`) to `v0.11.0` (`~> 0.11`); Root Switchable `v0.16.1` (`~> 0.16`) to `v0.22.1` (`~> 0.22`); Internationalization `v0.3.1` (unconstrained) to `v0.4.0` (`~> 0.4`). Admin `v2.34.1` requires Orderable, so the dummy now pins Orderable `v0.12.4` (`~> 0.12`). Dummy Admin home follows Admin `2.33`: Orderable and Trashable columns, `AdminHomeWidget`, and Stripe Admin screens at `/admin/sections/stripe`.
- `view_component` stays `4.19.0`.
- Security: lockfile-only dependency updates (root: action_text-trix 2.1.19→2.1.21, bcrypt 3.1.21→3.1.22, crass 1.0.8→1.0.10, devise 5.0.1→5.0.4, nokogiri 1.19.7→1.20.0, puma 7.2.2→8.2.1, rdoc 8.1.0→8.2.0, simplecov 0.22.0→1.3.3; dummy: bootsnap 1.19.0→1.27.1, kamal 2.9.0→2.13.0, nokogiri 1.19.7→1.20.0, rdoc 8.1.0→8.2.0).

### Upgrade notes
- Bump to **0.40.0**. No Stripe migration. Gemspec floors are unchanged.
- Development and dummy now load the pins listed above.
- Dummy hosts on Admin `2.33` or newer open the Stripe section at `/admin/sections/stripe`. `GET /admin` is the Admin widget home. Drop `root_section:` from `recording_studio_admin_for`.
- Compare [v0.39.6...v0.40.0](https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.39.6...v0.40.0)

## [0.39.6] - 2026-12-23

### Added
- `/plans` reads `config.plans_title` and `config.plans_subtitle`. Both default to nil, which keeps the locale title (`Pricing`) and subtitle. A set title or subtitle wins. An empty subtitle is left off the heading.

### Changed
- When the default subtitle is in use and the displayed plans offer fewer than two billing intervals, `/plans` uses `recording_studio.stripe.plans.subtitle_single_interval` (`Pick a plan. You can switch later.`) instead of `Monthly or yearly. You can switch later.`
- The Monthly / Yearly pill bar stays off when a group offers fewer than two intervals. Plan cards for that one interval still render. A group with two or more intervals still shows the pill bar.

### Upgrade notes
- Bump to **0.39.6**. No Stripe migration.
- Optional: set `config.plans_title` and `config.plans_subtitle` to override `/plans` copy. Leave them nil to keep the locale. Set `plans_subtitle` to `""` to hide that line.
- Hosts that copied `/plans` should pass `config.plans_title` and `config.plans_subtitle` when they are set, and leave `PlansComponent` `title:` / `subtitle:` unset when they are nil so the locale and the single-interval subtitle still apply. Direct `PlansComponent.new(title:, subtitle:)` callers keep `Copy::UNSET`, `nil`, and explicit strings.
- Hosts that overrode `recording_studio.stripe.plans.subtitle` should add `subtitle_single_interval` if a catalog can offer only one interval.
- Compare [v0.39.5...v0.39.6](https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.39.5...v0.39.6)

## [0.39.5] - 2026-12-23

### Changed
- Admin plan Trial uses a FlatPack switch labelled Offer a trial. The switch starts off when the plan has no trial. Trial days and Trial amount in cents stay hidden until the switch is on. Those fields use `e.g. 14` and `e.g. 100` as placeholders. Saving with the switch off clears an existing trial. The same switch is on plan edit and new plan.
- Default plan card lines inflect the host label. Quantity 1 uses the singular (`1 press kit`). Any other quantity uses the plural (`3 press kits`). Byte sizes, per-item ceilings, and a custom `plan_line` keep their current wording. A per-line `plan_card` label still replaces the automatic text.

### Upgrade notes
- Bump to **0.39.5**. No Stripe migration.
- Hosts that overrode Admin `_trial` should add the Offer a trial switch and hide the day and amount fields when it is off. Saving still posts `trial_days` and `trial_unit_amount`. Empty days still clears the trial. Reload JavaScript so the trial offer Stimulus controller loads.
- Hosts that omit `plan_line` pick up the automatic singular and plural. A custom `plan_line` is unchanged.
- Compare [v0.39.4...v0.39.5](https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.39.4...v0.39.5)

## [0.39.4] - 2026-12-22

### Changed
- Admin Product edit puts Save above the form. On a plan that is above the Name, Features, Trial, and Display tabs. Save uses FlatPack's default button until a field or Card line order differs from the saved Product, then it uses the primary button. Putting every field and the line order back returns Save to default. Save stays clickable in both states.

### Upgrade notes
- Bump to **0.39.4**. No Stripe migration.
- Hosts that overrode Admin Product edit should move Save above the tabs and attach FlatPack `flat-pack--unsaved-changes`. Field names, routes, and controller params are unchanged. The engine registers the Card line reorder Stimulus controller on importmap so a drag or ArrowUp / ArrowDown still marks the form unsaved.
- Compare [v0.39.3...v0.39.4](https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.39.3...v0.39.4)

## [0.39.3] - 2026-12-23

### Changed
- Admin plan Product Display and the new plan Pricing card list every card line in one Card lines list. That covers limits, meters, paywalls, and saved Custom lines. Each row shows the source name above the field, such as Press kits or Custom line. Drag a row or use ArrowUp and ArrowDown on its handle to reorder. Tick Hide to leave a line off the card. Type in a row to reword it. Blank keeps the automatic text. Hidden lines stay in the list. The live preview follows every change without saving. The separate Hide on the card checkboxes and the Custom order textarea are gone.
- `plan_card` metadata gains an optional `labels` hash of line key to custom text. `PlanFeatures` swaps in that text before hide and order apply. Blank text is dropped and an empty hash is left out. `Product.drop_plan_card_token!` removes a dropped line from `labels` too.

### Upgrade notes
- Bump to **0.39.3**. No Stripe migration. Saved cards without `labels` read as before.
- The form now posts `plan_card[order][]` once per line in list order. Controller params still accept the old newline `plan_card[order]` text. `PlanCardSettings.normalize` stores both as the same `order` array.
- Hosts that overrode Admin `_plan_card` should move to the Card lines list. Field names are `plan_card[order][]`, `plan_card[hide][]`, and `plan_card[labels][<key>]`. Custom lines keep `plan_card[extras]`.
- Locale keys `plan_card.hide_heading`, `hide_tooltip`, `hide_aria`, `custom_order`, and `custom_order_help` are gone. New keys are `plan_card.lines_heading`, `lines_tooltip`, `lines_aria`, `move_line`, `hide_line`, `hide_line_aria`, `custom_line`, and `custom_line_numbered`. Move host overrides to the new keys.
- Compare [v0.39.2...v0.39.3](https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.39.2...v0.39.3)

## [0.39.2] - 2026-12-23

### Changed
- The Display tab on plan edit shows a live pricing card preview. Unsaved Name, Features, Trial, and Display fields refresh that card through a Turbo Frame. The preview button is disabled. Preview does not save the Product or call Stripe.

### Upgrade notes
- Bump to **0.39.2**. No Stripe migration.
- Hosts that overrode Admin plan Product edit pick up the live Display preview. Field names, routes, and controller params are unchanged. The engine registers the preview Stimulus controller on importmap.
- Compare [v0.39.1...v0.39.2](https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.39.1...v0.39.2)

## [0.39.1] - 2026-12-22

### Changed
- Admin plan Product edit splits into four FlatPack tabs (Name, Features, Trial, Display) inside one Save form. The Trial tab drops the Paid trial heading. New plan still shows that heading. The Display tab shows the pricing card fields directly. New plan still keeps those fields in a Pricing card disclosure. Pack Product edit stays a short form. Sync from Stripe moves from under Save to a POST in the top nav.

### Upgrade notes
- Bump to **0.39.1**. No Stripe migration.
- Hosts that overrode Admin plan Product edit should pick up the four tabs, the Trial heading drop, and the Display fields without the Pricing card disclosure. Field names, routes, and controller params are unchanged.
- Hosts that copied the Sync from Stripe button under Save should move that POST into the page nav. It still shows only when Stripe is linked and catalogue writes are allowed.
- Compare [v0.39.0...v0.39.1](https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.39.0...v0.39.1)

## [0.39.0] - 2026-12-22

### Changed
- Recurring meter allowances live on the Product as `included_<meter>` and `reset_<meter>` (`week`, `month`, or `year`). Monthly and yearly Prices on that Product share the include. Unused included amounts do not roll into the next reset window.
- One-off packs stay on the Price. Pack Prices take optional `expiry_days` (default 365). Purchases store `expires_at` and `used_quantity`. `spend` burns the current window’s included amount first, then unexpired packs oldest `expires_at` first.
- `config.meters` starts empty. Hosts declare only the meters they use.

### Upgrade notes
- Bump to **0.39.0**. Run `bin/rails generate recording_studio_stripe:migrations` and `db:migrate` so allowance purchases gain `expires_at` and `used_quantity`. Existing packs get `expires_at` of `purchased_at` plus 365 days.
- Declare every meter in `config.meters`. The old `ai_tokens` and `api_calls` defaults are gone.
- Move recurring `included_<meter>` from each plan Price onto the Product, and set `reset_<meter>` when the window is not monthly. Complimentary plans store those keys on the Product too.
- Pack Prices can set `expiry_days`. Blank uses 365.
- Compare [v0.38.1...v0.39.0](https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.38.1...v0.39.0)

## [0.38.1] - 2026-12-22

### Changed
- Admin Pricing card names extra bullets Custom lines. Each line groups its text and icon. A saved line is numbered. When a saved line exists, the blank row is Add a new line. Fill that row and save to add a line. Clear the text on a line and save to remove it. Field names stay `plan_card[extras][index][key]`, `[text]`, and `[icon]`.
- Customer screens no longer pass `anchor_href` or `anchor_tooltip` into `flat_pack_page_nav`. `/plans`, `/billing`, `/billing/usage`, and the not-configured page drop that call. Change plan and cancel keep `back_href` and `back_tooltip`.

### Upgrade notes
- Bump to **0.38.1**. No Stripe migration
- Hosts that copied those customer views should drop the hard-coded close URL. Change plan still goes back to `/plans`. Cancel still goes back to billing.
- `recording_studio.stripe.nav.close` stays in the gem locale so a host helper can still label a close control.
- Hosts that overrode Admin `plan_card` locale keys should pick up the Custom lines copy. Field names are unchanged.
- Compare [v0.38.0...v0.38.1](https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.38.0...v0.38.1)

## [0.38.0] - 2026-12-22

### Changed
- Admin product forms pick the extra-line icon with `FlatPack::IconPicker::Component`. The field name stays `plan_card[extras][index][icon]`. A stored Heroicon name such as `star` or `phone` still fills the field. A blank value still saves no icon, and the public card still draws a check.
- The `flat_pack` gemspec floor is `>= 0.2.1`. Development and dummy pins move from GitHub tag `v0.2.0` to `v0.2.1`.

### Upgrade notes
- Bump to **0.38.0**. No Stripe migration
- Install FlatPack `0.2.1` or newer. FlatPack `0.1.x` no longer satisfies this gem
- Reload Flatpack CSS and JavaScript so the `flat-pack--icon-picker` controller loads. An importmap that pins Flatpack controllers with `pin_all_from` picks up the new file. An esbuild host that copied the register list adds `icon_picker_controller` and registers `flat-pack--icon-picker`
- Compare [v0.37.0...v0.38.0](https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.37.0...v0.38.0)

## [0.37.0] - 2026-12-21

### Added
- A limit `unit` can be any non-blank string, such as `bytes`, `minutes`, `seats`, `GB`, or `items`. Blank or omitted stays nil. `unit: "bytes"` still prints human sizes
- Optional `unit` on `config.meters`. `Meter#unit` reads that string from configuration. There is no meter column
- Admin plan forms show a B, KB, MB, or GB picker when a limit unit is `bytes`. The saved `limit_<name>` stays an integer byte count. A post that sends only `limits[name]` still stores that integer
- Admin limit labels append any other configured unit, such as `Recording time (minutes)`. Admin meter labels append a configured meter unit, such as `Included ai tokens (tokens)`

### Upgrade notes
- Bump to **0.37.0**. No Stripe migration
- A limit `unit` other than `"bytes"` no longer raises. Only the exact string `"bytes"` (after stripping) formats sizes and shows the Admin byte picker
- Product metadata still stores bytes as an integer. Admin posts may also send `limit_units[name]` with `B`, `KB`, `MB`, or `GB`
- Compare [v0.36.1...v0.37.0](https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.36.1...v0.37.0)

## [0.36.1] - 2026-12-21

### Changed
- `secret_key`, `publishable_key`, and `webhook_secret` read `STRIPE_SECRET_KEY`, `STRIPE_PUBLISHABLE_KEY`, and `STRIPE_WEBHOOK_SECRET` first. A blank or whitespace-only ENV value falls through to Rails credentials `stripe.secret_key`, `stripe.publishable_key`, and `stripe.webhook_secret`
- Missing or undecryptable credentials, or a boot with no `Rails.application`, leave the key unset. Boot, `db:prepare`, and asset builds still run without keys
- The install generator no longer writes ENV-only key assignments, so the credentials fallback stays in place. Explicit `config.secret_key`, `config.publishable_key`, and `config.webhook_secret` assignment still works

### Upgrade notes
- Bump to **0.36.1**. No Stripe migration
- Remove `config.secret_key = ENV[...]` (and the matching publishable key and webhook secret lines) from `config/initializers/recording_studio_stripe.rb` if that file still assigns ENV only. Those assignments overwrite the credentials fallback
- To keep keys in credentials, add `stripe.secret_key`, `stripe.publishable_key`, and `stripe.webhook_secret` with `bin/rails credentials:edit`. ENV still wins when it is set
- Compare [v0.36.0...v0.36.1](https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.36.0...v0.36.1)

## [0.36.0] - 2026-12-18

### Added
- Complimentary plans. A complimentary plan is a local Product and one $0 monthly Price. `stripe_id` is null. Staff grant it to a workspace and revoke it later. It does not expire. Paywalls, standing limits, and monthly included meters match a paid plan
- Admin: New Complimentary Plan, Grant Complimentary Plan, and Revoke on an active complimentary subscription. Those screens need Accessible `:admin` on the site-admin root

### Changed
- `/plans` and Cents per credit skip complimentary products
- Billing shows Complimentary and hides Manage billing on Stripe and Cancel for that subscription
- Checkout from a complimentary plan starts a new Stripe Checkout session. When the paid subscription becomes active, the complimentary row is canceled in the same transaction
- `StartPortalSession`, `CancelSubscription`, `ResumeSubscription`, and `ChangePlan` do not call Stripe for a complimentary subscription

### Upgrade notes
- Bump to **0.36.0** and run the new migration. `stripe_id` becomes nullable on Products, Prices, and Subscriptions. `customer_id` becomes nullable on Subscriptions. Products and Subscriptions gain `complimentary` (default false)
- Copy it with `bin/rails generate recording_studio_stripe:migrations`, then `bin/rails db:migrate`
- Existing rows stay paid. A null `stripe_id` is only valid when `complimentary` is true
- Cancel a live paid subscription before granting a complimentary plan in that plan group
- Compare [v0.35.0...v0.36.0](https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.35.0...v0.36.0)

## [0.35.0] - 2026-12-18

### Added
- Admin links an existing Stripe Product when Stripe is connected. Kind comes from the Product's active Prices: a recurring Price is a plan (a one-time trial fee on that Product stays a plan), and one-time Prices only are an extra pack. With no active Prices, metadata `kind` is used when it is `plan` or `allowance`, otherwise the link is a plan. The link form picks the Product first (the option shows the name, the kind, and the active Price count). A plan’s second step is titled Configure and sets plan group, paywalls, limits, trial, the pricing card, and whether the plan shows on `/plans`. An extra pack’s second step is titled Confirm and skips those fields. Linking imports that Product's Prices and merges `kind`, `subscription_type`, `limit_*`, and `trial_*` into the Stripe Product metadata
- Sync from Stripe on a linked Product (`POST /billing/admin/products/:id/sync`)
- `listed` on Products. Public is active and listed. Hidden is active and unlisted. Retired is archived in Stripe
- `CreditRates.rate_for` for a price whose Product is archived
- Optional display title on a plan (`plan_card["title"]`). Customer-facing plan titles use it. Blank falls back to the Stripe product name. Sync and product webhooks keep it

### Changed
- With Stripe connected, Admin no longer creates Products or Prices. Local mode still does. `CreateProduct` and `CreatePrice` stay available to callers
- `/plans` lists public plans only. Hidden plans stay purchasable from a direct checkout or change-plan link. Retired plans are not for sale and cannot be switched to. A current subscriber keeps paywalls, limits, included usage, cancel, resume, and a switch to a public plan
- `product.created`, `product.updated`, `price.created`, and `price.updated` update linked rows only. An unlinked Stripe Product is ignored and the webhook still returns 200. A linked Product update keeps `listed`, paywalls, the pricing card, and trial keys that were not in the Stripe payload

### Upgrade notes
- Bump to **0.35.0** and run the new migration. It adds `listed` (default false) and sets `listed` true for existing active plans, so those plans stay on `/plans`
- Copy it with `bin/rails generate recording_studio_stripe:migrations`, then `bin/rails db:migrate`
- `stripe_id` is already unique. Linking the same Stripe Product again is refused
- Create new Products and Prices in Stripe, then link them. A new link is hidden until **Show on plans page** is checked
- Product and price webhooks no longer insert catalogue rows. Link the Product first. Sync, or a later webhook, updates it
- Compare [v0.34.0...v0.35.0](https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.34.0...v0.35.0)

## [0.34.0] - 2026-11-19

### Changed
- Development and dummy git pins move to Recording Studio `v7.8.0` (`~> 7.8`), Accessible `v0.56.0` (`~> 0.56`), Metrics `v0.10.0` (`~> 0.10`), Trashable `v1.2.3` (`~> 1.2`), and FlatPack `v0.2.0` (`~> 0.2`). The dummy also pins Admin `v2.19.1` (`~> 2.19`), Logs `v0.8.2` (`~> 0.8`), Cache `v0.8.0` (`~> 0.8`), and Root Switchable `v0.16.1` (`~> 0.16`). Internationalization stays `v0.3.1`.
- Gemspec floors stay `recording_studio` `>= 7.0`, `< 8.0`, Accessible `>= 0.43.1`, `< 1.0`, and `flat_pack` `>= 0.1.360`. Hosts outside this sweep can stay on FlatPack `0.1.x`.

### Upgrade notes
- Bump to **0.34.0**. No Stripe migration.
- Hosts MUST run the Recording Studio 7.4, 7.5, and 7.7 migrations if they have not, then `bin/rails db:migrate`. Copy them from Recording Studio (`bin/rails generate recording_studio:migrations`). This gem does not ship them. The dummy app does not add them.
- 7.4 is `20261116230000_add_recording_studio_recordings_root_type_creation_index`. 7.5 is `20261117120000_enforce_recording_studio_recording_root_invariant`. 7.7 is `20261117200000_replace_recording_studio_recordings_root_index`.
- flat_pack 0.2.0 is supported; hosts moving to 0.2 must remove the manual `flat_pack/heroicons` importmap pin and any `flat-pack--icon` controller registration. Icons on plan cards and billing buttons are server-rendered SVG. `data-flat-pack--icon-name-value` is no longer emitted.
- Recording Studio 7.8's default layout backdrop `image_tag` in `app/views/recording_studio/shared/_default_layout.html.erb` sets `decoding="async"` and `fetchpriority="low"`. It does not set `loading`. FlatPack only wraps that tag in the page-layout background slot.
- Compare [v0.33.1...v0.34.0](https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.33.1...v0.34.0).

## [0.33.1] - 2026-11-18

### Changed
- Development and dummy git pins move to Recording Studio `v7.7.1`, Accessible `v0.54.1`, Metrics `v0.9.2`, Trashable `v1.2.1`, and FlatPack `v0.1.378`. The dummy also pins Admin `v2.19.0`, Logs `v0.8.1`, Cache `v0.7.1`, and Internationalization `v0.3.1`. Root Switchable stays `v0.16.0`.
- Gemspec floors stay `recording_studio` `>= 7.0`, `< 8.0`, Accessible `>= 0.43.1`, `< 1.0`, and `flat_pack` `>= 0.1.360`.

### Upgrade notes
- Bump to **0.33.1**. No Stripe migration.
- Hosts that install Recording Studio `v7.7.1` MUST run the Recording Studio 7.4, 7.5, and 7.7 migrations, then `bin/rails db:migrate`. Copy them from Recording Studio (`bin/rails generate recording_studio:migrations`). This gem does not ship them. The dummy app does not add them.
- 7.4 is `20261116230000_add_recording_studio_recordings_root_type_creation_index`. 7.5 is `20261117120000_enforce_recording_studio_recording_root_invariant`. 7.7 is `20261117200000_replace_recording_studio_recordings_root_index`.

## [0.33.0] - 2026-11-18

### Added
- `config.public_plans`, default false. When it is on, `/plans` renders for a visitor with no actor or no billing root. The page lists active plan products and active prices. Each card links to `config.public_plans_signup_path` with the label Sign up. That path is a host path or a zero-argument callable. The link does not add a plan or `return_to`. Guest HTML has no checkout form, portal form, subscription, Stripe price id, or customer id
- A signed-in visit with a billing root stays on the workspace plans page. With `public_plans` off, `/plans` still requires an actor and a root

### Upgrade notes
- Bump to **0.33.0**. No migration
- Leave `config.public_plans` unset to keep `/plans` signed-in only
- Set `config.public_plans = true` and `config.public_plans_signup_path = "/users/sign_up"` to show plans before sign-in. A zero-argument callable runs with `instance_exec` on the plans controller. A host `authenticate_user!` before_action is skipped for that guest request when the host defined one. Checkout and the portal stay signed in

## [0.32.0] - 2026-11-17

### Security
- Allowance Checkout stores the Stripe PaymentIntent id on the purchase. `charge.refunded` revokes unused credits from that pack. A full refund clears the unused credits. A partial refund clears `floor(credits × amount_refunded / amount)`. Repeat events use the cumulative `amount_refunded`, not a delta. Credits already spent are not pulled back below zero. The purchase stores `credit_shortfall` for that gap
- `charge.dispute.created` freezes the pack so those credits cannot be spent. `charge.dispute.closed` with status `won` or `warning_closed` unfreezes it. Status `lost` revokes the unused credits and records the same shortfall
- `checkout.session.async_payment_failed` records the allowance session as failed and grants nothing
- A charge or dispute with no allowance purchase is stored and ignored
- Subscription refunds and disputes are not handled. Hosts rely on Stripe's cancel-on-failure and dispute settings

### Upgrade notes
- Bump to **0.32.0** and run the new migration. It adds the PaymentIntent id, status, freeze flag, revoked credits, shortfall, and cumulative refunded amount on allowance purchases
- Copy it with `bin/rails generate recording_studio_stripe:migrations`, then `bin/rails db:migrate`
- In the Stripe Dashboard, keep the settings that cancel a subscription when payment fails and when a dispute is lost. This gem does not revoke a plan from `charge.refunded` or `charge.dispute.*`

## [0.31.0] - 2026-11-17

### Security
- `customer.subscription.created` and `customer.subscription.updated` re-read the Subscription when Stripe is configured and apply that price, status, and period. A failed read returns 503 and does not store the event. Local mode still uses the event payload
- `customer.subscription.deleted` stores `stripe_event_created` on the Subscription. An older subscription event cannot write `active` back over that cancel
- `ApplySubscription` does not move a canceled Stripe subscription id to another status

### Upgrade notes
- Bump to **0.31.0**. No migration
- When Stripe is configured, subscription created and updated webhooks follow the live Subscription. A read error is 503 and Stripe retries. Local mode still uses the event body
- A delete that arrives before the local row is stored and does not create a row. The next created or updated event reads Stripe and stores `canceled` when that Subscription is canceled
- A canceled Stripe subscription id stays canceled. A later event for that same id does not make the row active. A different Stripe subscription id still creates a new row
- In local mode the synthetic subscription id is stable for a workspace and plan group. An immediate local cancel stays canceled if checkout runs again on that id

## [0.30.1] - 2026-11-17

### Security
- Stripe Admin catalogue writes need Accessible `:admin` on the site-admin root. Create, update, archive, trial assignment, and any other non-GET on Products and Prices return 403 for `:view` and `:edit`. Read-only catalogue screens, including Cents per credit, stay on `:view`. New Product, Add Price, Edit, and the save buttons stay hidden without `:admin`

### Upgrade notes
- Bump to **0.30.1**. No migration
- Staff who change Products or Prices need `:admin` on the site-admin root. `:edit` can still open the catalogue and cannot change what customers are charged

## [0.30.0] - 2026-11-16

### Changed
- Stripe keys are optional at boot. A missing `STRIPE_WEBHOOK_SECRET` or `STRIPE_SECRET_KEY` logs one warning outside local mode and does not raise. Production, deploys, `db:migrate`, and asset builds start without those variables
- Outside local mode, a missing webhook secret makes `POST /webhooks/stripe` return 503 before the body is parsed. Nothing is stored. A bad or missing signature stays 400 when the secret is set. Local mode still accepts unsigned JSON. Production never accepts an unsigned event
- Checkout, the portal, and other Stripe calls raise `NotConfigured` (`MissingStripeKey`) at call time. HTML gets a 503 page. JSON gets 503 with an error body
- The demo catalogue seed skips the paid-trial Stripe price when the secret key is missing outside local mode, so `db:prepare` can finish
- The install template no longer ships `RECORDING_STUDIO_STRIPE_API_KEY` or `enable_feature_x`

### Added
- `config.require_secrets`, default false. `RECORDING_STUDIO_STRIPE_REQUIRE_SECRETS=1` turns it on. Production then raises `MissingWebhookSecret` or `MissingStripeKey`. `assets:precompile`, `assets:clean`, `assets:clobber`, `tailwindcss:build`, `tailwindcss:watch`, and `SECRET_KEY_BASE_DUMMY` still skip that check
- `Configuration#webhook_configured?`, `#configured?`, and `#missing_secrets` (env var names only). `RecordingStudioStripe.configured?` and `.webhook_configured?`. `to_h` includes `configured`

### Upgrade notes
- Bump to **0.30.0**. No migration
- Production now boots without `STRIPE_WEBHOOK_SECRET`. Set `config.require_secrets` or `RECORDING_STUDIO_STRIPE_REQUIRE_SECRETS=1` to keep a boot raise
- Webhook endpoints without a secret return 503 instead of 400 outside local mode. Stripe retries. Do not send live events until `STRIPE_WEBHOOK_SECRET` is set
- A screen that calls Stripe with no secret key renders “Billing isn't set up” at 503. JSON clients get `{ "error": "Billing isn't set up" }`

## [0.29.1] - 2026-11-15

### Fixed
- Checkout webhook replay ordering. A later subscription change stays in place when an older `checkout.session.completed` arrives again. When Stripe is configured, checkout reads the Subscription for the price, status, and period. A failed read returns 503 and does not store an active plan

### Security
- Dummy lockfile: `msgpack` 1.8.7 clears GHSA-73v3-wf97-vpgj. `puma` 8.0.3 clears the advisories reported against 8.0.2, including GHSA-86xc-wrr9-xmmq
- Development lockfile: `puma` 7.2.2. That is the first 7.x release that clears the same advisories. 7.1.0 has no later patch

### Upgrade notes
- Bump to **0.29.1**. No migration. No host change beyond the pin bump
- The gemspec does not depend on `msgpack` or `puma`. The lockfile updates above stay in this repo

## [0.29.0] - 2026-11-15

### Changed
- Requires `recording_studio` `>= 7.0, < 8.0`. Development and dummy pin tag `v7.0.0`
- Requires Accessible `>= 0.43.1, < 1.0`. Development and dummy pin tag `v0.43.1`
- `Billing.for` (what `Billable#billing` calls) uses `RecordingStudio.create_root_recording!`. The first call creates the workspace root and one `created` event. A later call returns that root and does not append another event
- `config.site_admin_recording` still looks up with `root_recording_for`. A missing admin root is nil and is not created
- Admin 2.15 removed `site_admin_recording_resolver`. `AdminSupport` sets Accessible `admin_root_resolver` only when the host has not (`||=`). The dummy names that root with `admin_root_resolver` and points Admin `access_recording_resolver` at `RecordingStudioAccessible.admin_root`
- Dummy `authorize_write` allows a persisted user to create a root. Core calls that check with `root_recording: nil`. Later writes still need an Accessible role on the root
- Development and dummy pins: Trashable `v0.16.1`, Admin `v2.16.0`, Root Switchable `v0.15.1`, Internationalization `v0.2.3`. Logs stay `v0.7.4`. Metrics stay `v0.8.0`. Cache stays `v0.6.3`. FlatPack stays `v0.1.360`

### Upgrade notes
- Bump to **0.29.0**. No Stripe migration. No webhook change
- Require Recording Studio **7.0** or newer, below **8.0**, and Accessible **0.43.1** or newer, below **1.0**
- Install Trashable **0.16.1**, Admin **2.16.0**, Root Switchable **0.15.1**, and Internationalization **0.2.3** when the host uses those addons. Logs **0.7.4** still resolves
- Seeds and setup that created a root by looking it up call `create_root_recording!` with an actor. `account.billing` does that for the workspace root. Do not call `create_root_recording!` from `site_admin_recording`
- `config.authorize_write` must allow a persisted actor when `root_recording` is nil. A check that rejects a nil root blocks every new root, including the first `billing` call
- Delete `RecordingStudioAdmin.configuration.site_admin_recording_resolver`. Set `RecordingStudioAccessible.configuration.admin_root_resolver` to the kept admin root recording. Point the mounted admin `access_recording_resolver` at `RecordingStudioAccessible.admin_root(context:)`. A host resolver still wins over the `AdminSupport` default

## [0.28.0] - 2026-11-14

### Changed
- Count limits use `Recording.kept`. The gem no longer filters `trashed_at` itself, and it no longer checks that the column exists. Restoring a trashed recording still enforces the cap
- Requires `recording_studio` `>= 6.14.0`. Development and dummy pin tag `v6.14.0`
- Requires Accessible `>= 0.42.0, < 1.0`. Development and dummy pin tag `v0.42.0`
- Trashable stays a development pin, now tag `v0.16.0`, not a gemspec dependency. Accessible loads Trashable's query entry, which registers the kept filter

### Upgrade notes
- Bump to **0.28.0**. No Stripe migration. No webhook change
- Require Recording Studio **6.14.0** or newer and Accessible **0.42.0** or newer, below **1.0**. Copy core migration `20261114090000_add_root_recording_id_to_recording_studio_events` if events do not yet store `root_recording_id`
- Install Trashable **0.16.0** so `Recording.kept` skips trashed rows. Without that filter, a count limit includes trashed recordings. This gem does not declare `recording_studio_trashable`. Accessible `0.42.0` requires Trashable `~> 0.10`, `>= 0.16.0` and no longer calls `recording_studio_trashable_kept_sql`

## [0.27.0] - 2026-11-14

### Added
- Optional `no_plan_limit` on count and quantity limits. With no live plan, `included` is that base, so `used`, `remaining`, `available?`, `over?`, `with_capacity!`, and `enforce!` honor it. `/billing/usage` shows the meter
- Optional `action` on a limit: `upgrade` (plans page) or `purchase` (a host path or callable). `action_label` overrides the button. `action_method` is a link unless it is `post`, `put`, `patch`, or `delete`. The button shows on a zero cap, and when the usage bar is warning or danger. No action means text only
- Optional `display` on a limit or meter: `count` (default, `3 of 4`, bytes still sizes) or `percent` (`75%`)

### Changed
- `no_plan_ceiling` is now `no_plan_limit` on per-item limits too. A live plan's `limit_<name>` still wins. Blank or 0 on that plan means none, with no fallback to the base
- Ending a subscription compares every kind with `no_plan_limit`. Dropping onto a lower base is a lowered limit. Nothing is deleted. New writes stay blocked, and the usage page shows over the limit
- `unit: "bytes"` prints human sizes for every aggregation: plan cards, the usage meter, `PlanLimitReached`, and Gates. The Admin field stays a raw integer
- A zero cap uses UsageMeter `limit: 0` ("None on plan"). A workspace with no live plan does not see "this plan" on `PlanLimitReached`
- The usage meter no longer shows a near-limit or over-limit status alert. The bar still warns at 80% and turns danger at the cap. The billing plan card still shows that alert
- `flat_pack` is now `>= 0.1.360`

### Upgrade notes
- Bump to **0.27.0**. No database migration. No webhook change
- Rename `no_plan_ceiling` to `no_plan_limit` in `config.limits`. The old key is ignored
- A count or quantity limit with `no_plan_limit` now allows that much with no live plan. Omit the key to keep none
- A plan that sets `limit_<name>` to blank or 0 does not fall back to `no_plan_limit`
- `plan_downgraded` on cancel now puts `no_plan_limit` in `limits_lowered[].to` for every kind. Nil is still unlimited for per-item, and none for count and quantity
- Byte quantities on cards, usage, and errors are sizes such as `5 GB`, not the raw integer
- `flat_pack` is now `>= 0.1.360`. UsageMeter accepts `limit: 0`, and Button `url:` submits a form
- Set `action`, `action_url`, `action_label`, and `action_method` on a limit when the usage card should offer Upgrade or Buy more. Omit `action` to keep the text only. The button shows at 80% or more, and on a zero cap. The usage card no longer renders a status alert
- Set `display` to `percent` on a limit or meter when the usage line should be a percentage. Omit it to keep `3 of 4`

## [0.26.0] - 2026-11-13

### Changed
- Meter and limit cards on `/billing/usage` use `FlatPack::Billing::UsageMeter`. The line reads usage of the cap, such as `63 of 100`. The bar warns at 80% and turns danger at the cap
- A zero cap stays off UsageMeter. The card shows one muted line, such as `Credits. None on this plan.` Usage already recorded reads `Credits. 5 used. None on this plan.`
- A meter that mixes plan include and extra packs keeps that split as the meter's description, such as `10m on this plan. 5m from extra packs.` The meter total is still included plus purchased
- The percent-used label, the `used/included` line, and the Breakdown dropdown are gone. `AllowanceCardComponent` is still the pack checkout button. It has no usage reading

### Upgrade notes
- Bump to **0.26.0**. No database migration. No webhook change
- `flat_pack` is now `>= 0.1.356`. UsageMeter shipped in that Flatpack version
- Hosts that copied these cards should render UsageMeter and drop the old progress bar. Do not keep a local 15% bar warning, a zero max, or a Breakdown menu. The status alert is still within 15% of the included amount, and still fires when usage is over the cap
- Dropped copy keys: `usage.credits_used`, `usage.used_of_included`, `usage.breakdown`, `usage.on_this_plan`, `usage.extra_packs`, `usage.total_this_period`, `usage.over_hint`. Added `usage.none_named`, `usage.used_none_on_plan`, and `usage.pack_split`. `usage.none_on_plan` remains

## [0.25.1] - 2026-11-13

### Changed
- The plan limit guard is mixed into `Recording` by the existing `:stripe` capability. `RecordingBilling` includes `PlanLimitGuard`, and core `apply_capabilities!` applies that module on each load. The `recording_studio_stripe.plan_limits` initializer is gone

### Upgrade notes
- Bump to **0.25.1**. No database migration. No webhook change. No host config change
- `before_create :assign_root_recording_id` still runs before the plan limit check. A host initializer that ordered itself around `recording_studio_stripe.plan_limits` should drop that name. Do not include `PlanLimitGuard` again

## [0.25.0] - 2026-11-13

### Changed
- The current plan card is `FlatPack::Billing::PlanSummary`. Its badge reads Active, Trial, Past due, or Canceled. The price and the renewal or trial line are separate
- Past due, a trial ending within 7 days, and a canceled plan use `FlatPack::Billing::StatusAlert` presets. Over a cap, and within 15% of a cap, use a custom title and style on the plan card and the usage card
- The group name sits above the summary. Ends this period and Change scheduled are a badge in the actions row plus an alert above the card. Stay on this plan and Keep this plan stay single-submit forms in that row. PlanSummary's footer slot is empty in Flatpack 0.1.356, so those pieces are not inside the card footer

### Fixed
- The dummy Admin switch includes `stripe_action_form`, so the sidebar can render that form

### Upgrade notes
- Bump to **0.25.0**. No database migration. No webhook change
- Hosts that copied the current plan card should render `FlatPack::Billing::PlanSummary`. The badge no longer says Current
- Canceling at period end is not the canceled status. The card keeps an Ends this period badge, a footer alert with the end date, and Keep this plan
- A scheduled change keeps a Change scheduled badge, a footer alert naming the next plan, and Stay on this plan
- `invoice.payment_failed` still stores `past_due`. The page uses the past-due alert. It does not add a second payment-failed banner for that same state
- Flatpack 0.1.356 `PlanSummary` renders an empty footer, so the group name and the end-of-period and scheduled-change alerts sit above the summary. The extra badges sit in the actions row

## [0.24.1] - 2026-11-13

### Security
- Unsigned Stripe webhooks are accepted only in development and test local mode. A missing or invalid signature is rejected with 400 everywhere else
- Production raises `RecordingStudioStripe::MissingWebhookSecret` on boot when `STRIPE_WEBHOOK_SECRET` is blank

### Changed
- Local mode is development or test with no Stripe secret key and no client. A missing key in any other environment is not local mode

### Upgrade notes
- Bump to **0.24.1**. No database migration
- Set `STRIPE_WEBHOOK_SECRET` before production boot. `assets:precompile`, `assets:clean`, `assets:clobber`, and a boot with `SECRET_KEY_BASE_DUMMY` do not raise, so a build can compile files without the runtime secret. The running app still rejects unsigned events
- Unsigned JSON is accepted only when Rails is in development or test, Stripe is not configured, and `STRIPE_WEBHOOK_SECRET` is blank. A Stripe key or client with no webhook secret is rejected in every environment, including development
- Production no longer writes local Checkout rows when the Stripe key is blank

## [0.23.2] - 2026-11-13

### Fixed
- Billing actions render one Flatpack button. Plan confirm, update card, stay, keep this plan, cancel, pack checkout, and Manage billing are a form with one submit. The dummy Admin switch uses the same form
- Portal and checkout forms set `data-turbo="false"` so the browser can leave for Stripe. Plan change, cancel, stay, and keep still post back here

### Upgrade notes
- Bump to **0.23.2**. No database migration. No webhook change
- A host that copied these buttons should use one form and one Flatpack submit. Do not put a button inside `button_to`. Set `data-turbo="false"` on portal and checkout forms

## [0.23.1] - 2026-11-13

### Changed
- Development and dummy pins: Recording Studio `v6.7.0`, Accessible `v0.32.0`, FlatPack `v0.1.356`, Metrics `v0.8.0`, Trashable `v0.14.0`, Admin `v2.13.0`, Root Switchable `v0.15.0`, Cache `v0.6.3`. Logs stay `v0.7.4`. Internationalization stays `v0.2.2`
- Accessible runtime range is `>= 0.32.0, < 1.0` (open lower bound for this 0.x gem). `recording_studio` stays `>= 6.5.0`. `flat_pack` stays `>= 0.1.341`

### Upgrade notes
- Bump to **0.23.1**. No database migration. No webhook change
- Hosts on Accessible 0.24 through 0.31 need `0.32.0` or newer, below `1.0`

## [0.23.0] - 2026-11-13

### Added
- Optional `downgrade_timing` on each `config.subscription_types` entry. `at_period_end` (default) still schedules downgrades and cancels at period end. `immediately` switches the Stripe Price now with proration, and cancel ends the Subscription now
- `plan_downgraded.recording_studio_stripe` after a webhook applies a lost paywall or a lower limit, including cancel and a Subscription Stripe ends after failed payments. The host decides what to do. Handlers must be safe to run twice

### Upgrade notes
- Bump to **0.23.0**. No database migration. Leave `downgrade_timing` unset to keep today's renewal and period-end behavior
- Set `"downgrade_timing" => "immediately"` on a plan group that should switch and cancel now. Any other value raises when config loads
- Subscribe to `plan_downgraded.recording_studio_stripe` to react when access is actually lost. Dedupe on `payload[:id]`. The payload lists `paywalls_lost`, `limits_lowered`, `reason`, `timing`, and `effective_at`. It does not include Stripe objects. In `limits_lowered`, nil on a per-item limit means unlimited. On cancel that ceiling is `no_plan_ceiling`. Nil on a count or quantity limit means the cap is gone
- `trial_started` and `invoice_paid` are unchanged. A `$0` invoice still does not emit `invoice_paid`

## [0.22.0] - 2026-11-12

### Added
- `credits_available?(minimum:)` and `record_credits(amount:, breakdown:, idempotency_key:)` on billing and on a subscription line. These record whole credits for a host hook such as Recording Studio AI, including after remaining hits zero
- Usage rows can store a JSON `breakdown` on the credits meter. `spend_usage` rows still store the tariff columns
- `/billing/usage` labels the credits meter bar with the percent used. Other meters keep the plain bar percent
- Admin Stripe screen **Cents per credit** compares active credit prices inside one currency, before tax and coupons

### Upgrade notes
- Bump to **0.22.0**. Copy migrations with `bin/rails generate recording_studio_stripe:migrations`, then `bin/rails db:migrate`. No webhook change
- Wire Recording Studio AI `usage_precheck` to `credits_available?(minimum:)` and `usage_handler` to `record_credits(amount: credits, breakdown:, idempotency_key:)`. `amount` is a positive integer. The breakdown Hash is stored and not priced again. A repeated key returns the first row
- The credits bar says `% used`, from usage / (included + purchased), capped at 100. Over the total, that is `100% used`. A zero total omits that label
- **Cents per credit** is read-only under the existing Stripe admin section. It skips trial prices, `kind=trial_fee`, $0 prices, prices with no credits, and inactive prices

## [0.21.0] - 2026-11-11

### Added
- Opt-in `per_item` limits. A consumer gem can cap one item, such as max file size, from the existing Product metadata key `limit_<name>`
- `LimitHandle#ceiling`, `#allows?`, and `#enforce_item!`. Optional `no_plan_ceiling` (positive integer) applies only when the workspace has no live plan. Optional `unit: "bytes"` is display only
- Plan cards render a per-item line such as "Up to 50 MB per file". The Admin Gates aggregation cell says "per item" and shows the no-plan ceiling when one is set

### Upgrade notes
- Bump to **0.21.0**. No database migration. No webhook change. A host that does not configure a `per_item` limit sees no change
- Add the limit in `config.limits` with `aggregation: "per_item"`. Example: `max_file_bytes: { aggregation: "per_item", label: "Max file size", unit: "bytes", no_plan_ceiling: 10.megabytes }`. Put the plan number in Product metadata `limit_max_file_bytes`, the same key shape as count and quantity
- `ceiling` reads that metadata from the live plan in the limit's subscription type (`Subscription.current_for`, so `past_due` still counts). When the plan omits the key, `ceiling` is nil. nil means this gem is not capping the item. The consumer applies its own code max
- A workspace with no live plan, including a canceled plan, gets `no_plan_ceiling`. When that setting is omitted, `ceiling` is nil there too
- Call `allows?` or `enforce_item!(amount)`. `enforce_item!` raises `PlanLimitReached` and does not take an advisory lock. `used`, `remaining`, `over?`, `available?`, `enforce!`, and `with_capacity!` raise on a per-item limit. `enforce_item!` raises on count and quantity limits
- The Recording create gate and `/billing/usage` skip per-item limits

## [0.20.0] - 2026-11-10

### Added
- Admin **Gates** screen under Stripe. It lists every declared paywall, limit, and meter: kind, key, label, limit aggregation, and which Products use it (`No plan` when none do)
- Quantity limits with no `register_limit_usage` block show **No usage reader** on the aggregation cell

### Changed
- Meter and paywall **names** come from `config.meters` and `config.paywalls` only. Admin no longer creates, deletes, or renames those declarations
- Boot sync removes Meter and Paywall rows whose key is not in config, and strips Product ticks, plan-card tokens, usage, packs, and Price `included_*` / allowance meter keys for those names
- Admin Meters and Paywalls stay as name lists. Product paywall ticks, Product `limit_*` fields, and Price `included_*` fields still edit plan numbers
- Bump to **0.20.0**. No database migration. No webhook change

### Removed
- Admin New meter and New paywall forms, and the engine `admin/meters` and `admin/paywalls` create routes

### Upgrade notes
- Bump to **0.20.0**. No database migration. No webhook change
- Declare meters and paywalls in the host initializer (`config.meters`, `config.paywalls`). DB-only meters and paywalls are removed on boot
- Bookmarks to `{mount}/admin/meters/new` and `{mount}/admin/paywalls/new` now 404. Open Gates, or edit numbers on the Product and Price screens

## [0.19.0] - 2026-11-06

### Changed
- Stripe Admin forms, `/billing` Manage billing, and `authorize_role!` deny when Accessible is not loaded. They no longer allow on a missing constant, and they no longer run `config.authenticate`
- Development and dummy pins: Recording Studio `v6.5.0`, Accessible `v0.24.2`, Metrics `v0.7.3`, Trashable `v0.12.3`, Logs `v0.7.4`. Dummy Internationalization `v0.2.2` (v0.1.7 still declares `recording_studio ~> 4.2`, which cannot resolve 6.5.0). Dummy Admin stays `v2.7.0`. Runtime floor: `recording_studio` `>= 6.5.0`

### Upgrade notes
- Bump to **0.19.0**. No database migration. No webhook change
- Install Recording Studio **6.5.0** or newer. Accessible stays `~> 0.24` (this repo pins `v0.24.2`)
- Grant Accessible roles on the workspace and on `config.site_admin_recording`. Missing Accessible is forbidden on billing money actions and on Stripe Admin forms. Manage billing on Stripe stays hidden unless Accessible grants `:admin`
- `config.authenticate` is unused. Delete it from the host initializer. Accessible is required
- Dummy Internationalization is `v0.2.2`. Hosts that pin `v0.1.7` keep that pin; that tag still declares `recording_studio ~> 4.2`
- Set `RecordingStudio.configuration.authorize_write` before 6.5.0. Dummy checks Accessible `:edit` on the workspace root (and `:admin` when writing an Access grant). First Access rows come from `bootstrap_owner_access!` / `grant_access`. Dummy does not allow an Access write because `recordable.actor` is the writer. Missing authorizer raises. `actor.present?` is not a write policy

## [0.18.0] - 2026-11-04

### Changed
- Stripe Admin forms authorize against `config.site_admin_recording` only. They no longer pick the first recordable with `stripe_admin` enabled. `Admin::BaseController::AdminContext` and `default_stripe_admin_recording` are gone
- Public `RecordingStudioStripe.site_admin_recording_for` resolves that setting. A zero-argument callable runs with `instance_exec` on the controller. A callable that takes `controller` or `controller:` receives the controller
- The default Admin `site_admin_recording_resolver` from `AdminSupport` uses that setting, then `context.access_recording` if the setting is missing or does not resolve a `:stripe_admin` recording. The fallback is returned only when that recording's type has `:stripe_admin` enabled. A host resolver still wins (`||=`)
- Development and dummy lockfiles pin `rack` `3.2.8`, `loofah` `2.25.3`, `nokogiri` `1.19.7`, and `rails-html-sanitizer` `1.7.2` so Bundler Audit clears the current GHSA advisories for those gems

### Upgrade notes
- Bump to **0.18.0**. No database migration. No webhook change. Latest tag is `v0.17.0`; `main` holds untagged `0.17.1`
- Set `config.site_admin_recording` to the site-admin workspace recording, the admin root recordable, or a callable that returns one of those. If the setting is missing or returns nothing, Stripe Admin forms respond 403. They do not fall back to `klass.first`. User billing screens (`/plans`, checkout, portal) are unchanged
- Delete uses of `RecordingStudioStripe::Admin::BaseController::AdminContext`. Call `RecordingStudioStripe.site_admin_recording_for(controller)` instead of Admin's resolver with that struct
- A `->(controller) { ... }` lambda is supported. A zero-argument `lambda { ... }` still runs as `instance_exec` on the controller, same as `config.current_actor`

## [0.17.1] - 2026-11-04

### Changed
- Bump to **0.17.1**. This release was never tagged from the earlier FlatPack Collection work
- Runtime floors: `recording_studio` `>= 6.3.0`, `recording_studio_accessible` `~> 0.24`, `flat_pack` `>= 0.1.341`. Development pins: Recording Studio `v6.3.0`, Accessible `v0.24.0`, FlatPack `v0.1.341`, Metrics `v0.7.2`, Trashable `v0.12.2`, Cache `v0.6.2`, Logs `v0.7.3`, Root Switchable `v0.11.4`. Dummy Admin stays `v2.7.0`. `view_component` stays `4.19.0`
- Checkout success and cancel URLs rebuild from the request scheme, host, and port. `success_path` and `cancel_path` must be site-relative
- Billing and usage cards stack their body through FlatPack `Collection` (`as: :list`, `layout: :stack`, `gap: :md`) instead of a custom flex column. `stripe_card_stack` still takes the same parts
- The Admin pricing-card disclosure uses that Collection for its fields. Hide-on-the-card and Extra line are FlatPack `SectionTitle` (`size: :sm`, `spacing: :none`). Extra line help is the subtitle. The hide tooltip stays on `SectionTitle` `trailing`. Copy is unchanged
- `density: :rows` What’s included is FlatPack `Collapse` (`id:` is `plan-included-<product-id>-<interval>`, `title:`, `open: false`, `border: false`). `density: :auto` keeps a native `details` sibling of the feature list, because Collapse `[hidden]` cannot stay closed on a phone and open from `md` without a second list or a CSS override. `density: :cards` still has no disclosure. Copy key `plans.included` is unchanged

### Removed
- The `widen_recording_studio_requirement` Bundler prepend

### Upgrade notes
- Bump to **0.17.1**. No database migration. No webhook change
- Accessible is now `~> 0.24`. Hosts on 0.22 or 0.23 need to move to 0.24
- Recording Studio is now `>= 6.3.0`. FlatPack is now `>= 0.1.341`
- `rack` in the lockfiles is `>= 3.2.8` (GHSA-2j8w-xcrc-x985, GHSA-5v64-555j-wjxm, GHSA-p8x9-v4hv-2w4g, GHSA-wvg4-6p58-3gh3)
- Development and dummy pin `minitest` `< 6` so `Object#stub` stays available to the gem suite
- `stripe_card_stack` now renders a FlatPack Collection list (`ul`/`li`) instead of a `div`. Hosts that styled the old flex wrapper may need to update. Hosts that copied `flex h-full flex-col gap-4` should render `FlatPack::Collection::Component` with `as: :list`, `layout: :stack`, `gap: :md`, and `class: "h-full"`
- Hosts that replaced the Admin `_plan_card` partial should drop the raw `<p>` headings and use `SectionTitle` for Hide on the card and Extra line
- Hosts that render `density: :rows` get a FlatPack Collapse instead of `details`/`summary`. Hosts that styled that markup may need to update. `density: :auto` is still native `details`

## [0.17.0] - 2026-10-28

### Changed
- On `/billing`, a trialing plan uses FlatPack's primary badge (`style: :primary`) instead of info. Current stays success. Type, past due, scheduled change, and ending badges are unchanged
- The live plan name on `/billing` uses FlatPack `PageTitle` `variant: :h2` (`--page-title-h2-size`). Price copy under the name is still the subtitle. `/plans` cards stay `h3`
- The current-plan card puts the group name (Studio, Inbox) as muted `--text-xs` text above the plan name when more than one subscription type is configured. Trial, Current, and the other status badges sit top-right
- A live card shows relative timing from `current_period_end` in brackets after the price. Trialing is "$29/month (Trial ends in 2 days)", "$29/month (Trial ends in 1 day)", or "$29/month (Trial ends today)". A current paid plan is "$29/month (Renews in 21 days)", "$29/month (Renews in 1 day)", or "$29/month (Renews today)". Past due and canceling omit the brackets

### Upgrade notes
- Bump to **0.17.0**. No database migration. No webhook change
- Hosts that replaced `CurrentPlanComponent` should paint Trial with `FlatPack::Badge` `style: :primary` and the plan name with `FlatPack::PageTitle` `variant: :h2`. Current stays `style: :success`. Show the group as muted `--text-xs` text above the name, not as an info badge. Put status badges top-right. Put relative timing from `current_period_end` in brackets after the price subtitle. `/plans` density and `PlanCardComponent` are unchanged
- Translate `recording_studio.stripe.billing.trial_ends_in`, `trial_ends_today`, `renews_in`, and `renews_today` in host locale files. Dummy French already has them

## [0.16.0] - 2026-10-28

### Changed
- `PlansComponent` takes `density:` (`:auto`, `:cards`, or `:rows`). The default is `:auto`. The page wrapper sets `data-plan-density`. On a phone each plan is a compact row. The name stays on one line, the marketing subtitle hides, the price is smaller, and the feature list sits behind What’s included. From the `md` breakpoint the group is still a Flatpack Grid (two columns, then three from `lg`), and each card shares four subgrid rows (name, price, button, feature list)
- `density: :cards` keeps that tall card at every width, including a phone. `density: :rows` keeps the compact row at every width and lays the plans out with `FlatPack::Collection` (`as: :list`, `layout: :stack`, `gap: :sm`)
- `PlanCardComponent` takes the same `density:`. Its default stays `:cards`, so a host that renders one card still gets the tall card. `PlansComponent` passes its density through. `PlanCardComponent::DENSITIES` is the allowed list. An unknown density raises `ArgumentError`
- `PlanCardPrice` sizes the amount and the unit with classes. `:cards` keeps the h2 amount and the large unit. `:auto` and `:rows` use a smaller amount on a phone. `:auto` restores the h2 amount from `md`. `render(view:, price:, trial:, offer:)` still works
- On the desktop card, the primary action sits at the top of the shared button row. Checkout is one `form_with` around the Flatpack submit button. Current, Upgrade, and Downgrade wrap in the same outer box, so Choose, Try, Current, and Upgrade share one Y. Amounts sit at the bottom of the price row (`justify-end`) with shared `md:pb-4`. A trial offer adds `md:pt-8 md:gap-4` above the amount. On a phone the trial badge sits after the plan name, and the price row uses `max-md:py-2`

### Upgrade notes
- Bump to **0.16.0**. No database migration. No webhook change
- `/plans` now uses `density: :auto`. A host that wants the tall card on a phone passes `density: :cards` to `PlansComponent`
- `PlanCardComponent` still defaults to `density: :cards`. A host that renders cards itself and wants the phone row passes `density: :auto` or `density: :rows`
- Hosts that replaced `PlanCardComponent` keep their own markup. The engine page passes `density:` into that component. A replacement that does not accept `density:` raises `ArgumentError` for an unknown keyword. Accept `density:` and ignore it, or branch on `:auto`, `:cards`, and `:rows`
- `config.layout` is unchanged. It does not choose plan density
- Copy key `recording_studio.stripe.plans.included` is What’s included. Translate it in host locale files
- `PlanCardPrice` no longer sets an inline font-size. Optional `root_class:`, `amount_class:`, and `unit_class:` replace the default classes
- Hosts that replaced `PlanCardComponent` should keep one submit control in the checkout form (no nested `button_to` around a Flatpack Button). Keep amounts on one baseline across a card group. Put extra trial padding above the amount. On a phone, put the trial badge after the plan name

## [0.15.0] - 2026-10-27

### Changed
- Requires `recording_studio` `>= 6.2.0` (was `>= 6.1.0`). Development and dummy pins are GitHub tag `v6.2.0`
- Engine screens still use `recording_studio/default_layout`. That layout reads `content_for :background_image` and `content_for :page_width`
- `/plans` centers its title and subtitle with `PlansComponent` (`align: :center`). It does not set `content_for :title`, so the layout does not draw a second heading
- A blank `plans.subtitle` is omitted. `PlansComponent` passes `Copy.value(@subtitle, "plans.subtitle").presence` to `FlatPack::PageTitle`. The gem English subtitle stays "Monthly or yearly. You can switch later." Dummy English no longer overrides that key, so `/plans` shows the line
- Requires `flat_pack` `>= 0.1.327`. Development and dummy pins are GitHub tag `v0.1.327`
- The plans page heading and each group heading use `fp-on-backdrop`. FlatPack applies the backdrop text tokens only when `[data-flat-pack-layout-background]` is set. The title uses the backdrop content color. The subtitle uses the muted backdrop color through the remapped surface token. Plan cards sit outside that class and keep their surface text
- Interval pills use FlatPack's pill track with `style: :primary`. The track sets `--tabs-pill-list-background-color` to `--surface-background-color`, so Monthly and Yearly sit on a light surface over a photo. The active pill uses the primary button colors. A plain `bg-` class on the pill is removed by Tailwind merge because the track's own background class comes later. The same class includes `mb-4`, so the switch stays clear of the plan cards under the page title and under each group heading
- The plans page title uses FlatPack `size: :display`. When more than one plan group is shown, a `FlatPack::Divider` sits above each group title. Over a layout photo that rule uses `--backdrop-muted-content-color`. Without a photo it keeps the surface border
- `/plans` calls `recording_studio_background_image` with `RecordingStudioStripe.configuration.plans_background_image`. The setting defaults to nil, which leaves the backdrop unset. The dummy app sets it to `/plans-backdrop.svg`
- Plan cards in a group share four subgrid rows: name, price, button, then the feature list. The button row lines up across that row of cards. A trial badge sits in the price row above the amount, and the amount sits on the bottom of that row. `PlanCardPrice` does not add its own vertical padding. A card with no Price keeps the four rows and leaves the price and button rows empty

### Upgrade notes
- Bump to **0.15.0**. Install Recording Studio **6.2.0** or newer. No database migration
- A host on Recording Studio 6.1.0 has to upgrade before this gem. Screens that set neither slot look the same
- Call `recording_studio_background_image(url)`, or set `content_for :background_image, url`. The default layout passes that URL to `FlatPack::PageLayout` as a decorative image (`alt=""`, `loading="lazy"`). A blank URL leaves the page unchanged
- Call `recording_studio_page_width(:wide)`, or set `content_for :page_width, :wide`. Allowed values are `:narrow`, `:default`, `:wide`, and `:full`. A blank value stays `:default`
- This repo does not copy `default_layout` into the dummy app. A host layout that replaces the default reads `content_for(:background_image)` and `content_for(:page_width)`
- `/plans` draws the centered title in the page. The document title on that screen falls back to the app name, because the layout uses `content_for :title` for both the tab and the heading
- Set `recording_studio.stripe.plans.subtitle` to `""` to hide that line. A host that keeps the gem translation still sees it
- Install FlatPack **0.1.327** or newer. Older FlatPack builds do not ship `.fp-on-backdrop`, so the plans title stays on the surface color over a photo
- Set `config.plans_background_image` to a public path or URL when `/plans` should show a decorative backdrop. Leave it nil to keep that page plain
- Hosts that replaced `PlanCardComponent` should render the name, price, button, and feature list as four rows of one subgrid. The grid item and the card body use `grid row-span-4 grid-rows-subgrid`. Flatpack Card rejects `style:`, and its `flex` class beats a normal `grid` utility, so the card uses `[display:grid]! [grid-template-rows:subgrid]! [grid-row:span_4]!`. Put a trial badge inside the price row and align that row to the bottom. Drop the card footer and `py-[var(--card-padding-md)]` on the price
- Hosts that replaced the interval pills should render `FlatPack::Button::Pill` with `track: true` and `style: :primary`, and set `--tabs-pill-list-background-color` to `var(--surface-background-color)` on that element. Add `mb-4` on that element so the switch stays clear of the cards. Passing `class: "bg-[var(--surface-background-color)]"` does not paint the track

## [0.14.0] - 2026-10-27

### Changed
- Requires `recording_studio` `>= 6.1.0` (was `~> 4.1`) and Accessible `~> 0.22`
- Requires `view_component` `>= 4.14, < 5`. This repo locks `4.19.0`. `flat_pack` is a direct dependency at `>= 0.1.315` (this repo pins `0.1.319`)
- `RecordingStudioStripe.configuration.layout` selects the layout for engine screens
- Customer and staff screens set `content_for :title` and `content_for :subtitle`, and call `flat_pack_page_nav` for back and close
- Cards use `background`, `border`, and `shadow` instead of `style`

### Upgrade notes
- Bump to **0.14.0**. Install Recording Studio **6.1.0** or newer, Accessible **0.22.x**, and FlatPack **0.1.315** or newer. The gemspec depends on `flat_pack` directly. `view_component` stays below 5
- Remove `include RecordingStudio::UsesDefaultLayout` and `layout "recording_studio/default_layout"` from host controllers that copied the old engine. Call `recording_studio_layout { RecordingStudioStripe.configuration.layout }`
- `config.layout` defaults to `nil`. That uses `RecordingStudio.configuration.layout`, then `"recording_studio/default_layout"`. Assign a layout name, `false`, or a callable that takes `controller:` and returns a String, `nil`, or `false`. Anything else raises `ArgumentError`
- Replace `recording_studio_page_nav` with `content_for :title`, `content_for :subtitle`, and `flat_pack_page_nav(round: true, style: :default, back_href:, back_tooltip:, anchor_href:, anchor_tooltip:)`. Put extra actions in `register_page_nav` or `content_for :page_nav_right`. Do not also render a page-level `FlatPack::PageTitle` in the view body
- `FlatPack::Card` no longer takes `style:`. Pass `background:`, `border:`, and `shadow:`
- Logs, Metrics, Cache, Internationalization, and Root Switchable may still declare `recording_studio` below 6. Load `test/support/widen_recording_studio_requirement.rb` from the host Gemfile before Bundler evaluates those gemspecs, or wait until those gems allow 6.1
- No database migration

## [0.13.0] - 2026-10-19

### Added
- `trial_started.recording_studio_stripe` after commit, once per local Subscription, when it is first saved as `trialing` or first changes to `trialing`
- `invoice_paid.recording_studio_stripe` after commit for `invoice.paid`, with `amount` (Stripe `amount_paid`), `currency`, `invoice_id`, `billing_reason`, `subscription_status`, local `subscription_id`, `customer_id`, and `root_recording_id`, and `first_payment`
- A trial-fee invoice (a `kind=trial_fee` Price line, and no other positive line) does not emit `invoice_paid` and does not count as the first payment
- `RecordingStudioStripe::ProcessWebhook.replay` republishes an unpublished domain event from the stored webhook. The webhook row keeps the invoice snapshot and subscription status used to rebuild. Replay does not call Stripe
- Table `recording_studio_stripe_domain_events`

### Upgrade notes
- Bump to **0.13.0**. Copy migrations with `bin/rails generate recording_studio_stripe:migrations`, then `bin/rails db:migrate`. A development database that already ran the removed migration `20261019140000` needs `bin/rails db:drop db:setup`. Saving a Subscription before the domain-events migration does not raise. Invoice events on a host that has not migrated are dropped. Replay the stored webhook after migrating to rebuild one. A negative `table_exists?` answer is cached on the connection until the process restarts
- Subscribe to `RecordingStudioStripe::DomainEvents::TRIAL_STARTED` and `INVOICE_PAID`. Payload `schema_version` is `1`. It includes `billing_reason` and `subscription_status`. `subscription_status` of `canceled` is not a conversion signal. Dedupe on `payload[:id]`. Delivery is at-least-once. `published_at` is set only after the notification returns. A crash keeps a lease (`publish_claimed_at`, default 5 minutes, `config.domain_event_publish_lease`) until the sweep retries it
- `first_payment` is true for a positive `subscription_create` that is not a trial fee, when that local Subscription has no `invoice_paid` row yet. Later invoices are `first_payment` only when `metadata["payments_tracked"]` is set. This version sets that flag on create. The migration also sets it for Subscriptions already `trialing` or `incomplete`, so a trial converting to paid can be the first payment. The migration does not set the flag for `incomplete_expired`, `active`, `past_due`, `unpaid`, `paused`, or `canceled`, so the next invoice on those rows is `first_payment: false`. That includes a `past_due`, `unpaid`, or `paused` Subscription that has never paid. Reusing a local row for a new Stripe Subscription does not report `first_payment` again once an `invoice_paid` row exists
- `amount_paid` of 0 does not emit `invoice_paid`, and an unknown Price on that invoice does not retry. `invoice.paid` still moves `past_due` to `active`. A positive invoice whose Price is not in the catalogue yet keeps that status change, stores `prices_pending`, and emits on replay or the pending sweep after the Price syncs. A later invoice for that Stripe subscription waits with it, so `first_payment` follows arrival order. The wait is bounded: `config.prices_pending_alert_after` (default 1 day) reports a still-missing Price once (`prices_pending_alerted_at` on the snapshot). A missing Subscription is reported separately (`missing_subscription_reported_at`), including after the Price alert. `config.prices_pending_max_hold` (default 3 days) lets later invoices emit. After that, the later invoice can be `first_payment: true`, and the older one stays pending and replays with `first_payment: false` if its Price syncs. `PricesPending.release!(webhook)` clears the flag under a row lock, reports after commit, and does not emit. Replaying a released webhook whose Price is still missing marks it pending again. One webhook that raises during the sweep is reported and does not stop the rest. An invoice with no Stripe subscription id returns 200. An unknown Stripe subscription id returns 503. Ordering races are logged. Other deferred webhooks are reported
- Schedule `recording_studio_stripe:publish_pending_domain_events` or `PublishPendingDomainEventsJob`. The sweep retries with no cap. Each failed notification increments `publish_attempts` and puts that count on the error report. No new Stripe dependency, and no dependency on Conversions
- Webhook rows from older versions have no invoice snapshot. Replaying those does not invent an event

## [0.12.1] - 2026-10-16

### Changed
- Development and dummy pins for `recording_studio_trashable` moved from `v0.10.0` to `v0.11.0` (Git tag `v0.12.1`)

### Upgrade notes
- No application migration and no gem API change. The version constant on that tag stayed `0.12.0`. Install trashable `0.11.0` when you follow the dummy Gemfile pins

## [0.12.0] - 2026-10-14

### Changed
- Billing `ApplicationController` uses `RecordingStudioAccessible::ControllerAuth` for actor, root, and require-root (stripe-shaped options: no authenticate before_action, `require_actor`, resolvers, plain responses)
- Depends on `recording_studio_accessible` `~> 0.18` (was optional via the host/dummy only)
- `authorize_role!` stays on the gem: Accessible when loaded, otherwise `config.authenticate`, otherwise fail closed (same as main). ControllerAuth has no authenticate fallback
- `protect_from_forgery with: :exception, prepend: true` is declared before `ControllerAuth` so `:verify_authenticity_token` runs ahead of host auth and require-root filters

### Upgrade notes
- Bump to **0.12.0** and install Accessible **0.18.x** (pin GitHub tag `v0.18.0` until a newer 0.18.x tag ships)
- Public controller methods stay the same: `current_actor`, `current_billing_root`, `require_root_recording!`, `authorize_view!` / `authorize_edit!` / `authorize_admin!`, `config.authenticate`. `current_billing_root` is not a view helper (same as main; only `billing` is)
- `config.current_actor` and `config.current_root_recording` still override host helpers. No migration

## [0.11.0] - 2026-10-12

### Added
- Staff Admin flashes, “Staff only.”, and Admin Definitions chrome that the Admin gem resolves at render (section/screen titles, nav link text, screen buttons, row actions, widget titles/info) resolve through `recording_studio.stripe.admin.*` with English `default:`
- Regression test scans every `lib/**/*.rb` and refutes `i18n.load_path` / `I18n.load_path`
- Dummy always-loaded host override on rarely shown `admin.plan_card.hide_aria` (boot-order guard), plus render-level flash/staff-only/definition assertions

### Changed
- Admin controller notices and forbidden plain text use `Copy.t(..., default:)` (English output unchanged)

### Upgrade notes
- Bump to **0.11.0** (minor: hosts can translate Admin flashes and resolvable Definitions chrome). No migration
- English output stays the same. Admin screen/section **subtitles** stay English literals (Admin search reads subtitle raw). Admin column headers remain untranslated. **Cell values** stay English literals
- Model validation messages and lib/service raised messages stay main’s English; translate only at controller/view render sites
- Hosts override with the same nested keys under `recording_studio.stripe.*`. No engine `i18n.load_path` initializer
- Public helpers and `RecordingStudioStripe::Copy` are unchanged

## [0.10.0] - 2026-10-09

### Added
- Staff Admin form copy (Products, Prices, Meters, Paywalls under the engine) resolves through `recording_studio.stripe.admin.*` I18n keys
- English keys ship in `config/locales/en.yml` under `en.recording_studio.stripe.admin`

### Changed
- Admin form views under `app/views/recording_studio_stripe/admin` use `t("recording_studio.stripe.admin...")` (English output unchanged)

### Upgrade notes
- Bump to **0.10.0** (minor: hosts can translate staff Admin forms). No migration
- English Admin forms stay the same. Catalog data (Product names, Price amounts, paywall/meter labels, card extras) is still not translated
- Admin section/screen chrome from `RecordingStudioStripe::Admin::Definitions` (list titles, table column headers, “New Product” buttons) stays English hard-coded; only the gem’s own form views moved
- This gem never shipped a top-level `recording_studio_stripe.*` locale namespace. Host overrides use `recording_studio.stripe.*` (including the new `admin` branch)
- To translate Admin forms, copy `recording_studio.stripe.admin.*` from `config/locales/en.yml` into the host locale file
- Public helpers and `RecordingStudioStripe::Copy` are unchanged

## [0.9.0] - 2026-10-08

### Added
- Customer billing copy resolves through `recording_studio.stripe.*` I18n keys
- Engine ships English only in `config/locales/en.yml`
- Dummy hosts English and French, with a language selector in the top nav

### Upgrade notes
- Bump to **0.9.0** (minor: hosts can translate customer billing screens). No migration
- English screens stay the same. Leave `PlansComponent` / `UsageComponent` `title:` and `subtitle:` unset to follow the locale. A passed string, including `nil`, still wins
- To offer another language, copy `recording_studio.stripe.*` from `config/locales/en.yml` into the host (`config/locales/fr.yml` is the dummy starting point) and list that locale on the host. Add Recording Studio Internationalization when you want the language selector
- Do not expect a French file from this gem. Product names, prices, and other stored catalog copy are not translated
- Staff Admin screens stay English

## [0.8.9] - 2026-09-30

### Added
- Standing limits accept `aggregation`: `count` (default) or `quantity`
- `RecordingStudioStripe.register_limit_usage` (and `config.register_limit_usage`) supplies the current integer for a quantity limit
- `LimitHandle#enforce!` and `LimitHandle#with_capacity!` raise `PlanLimitReached` when the requested quantity does not fit
- `with_capacity!` runs the write in the same transaction as the check, under a Postgres advisory lock for that root and limit

### Changed
- `LimitHandle#available?` requires a positive integer, the same rule as `enforce!` and `with_capacity!`. Calling it with no argument still checks 1

### Upgrade notes
- Existing `config.limits` entries stay count limits. Omit `aggregation` and press-kit caps keep working, including create, restore, and move
- A quantity limit does not need `recordable_type`. Register a usage provider before reading `used`. A missing provider raises `ArgumentError`
- The provider receives the root recording and must return a non-negative integer. Negative or non-integer results raise `ArgumentError`
- Product metadata is still `limit_<name>` on the Product. Monthly and yearly Prices share it. Nothing resets on a billing period
- Recording create, restore, and move enforce count limits only. Call `with_capacity!` from the gem that knows the quantity
- Put the usage write inside the `with_capacity!` block, on the same database connection. `enforce!` does not reserve capacity for a later transaction
- Postgres holds the advisory lock until that transaction ends. Other databases skip the lock, as they do for count creates
- A quantity `PlanLimitReached` says “Upgrade, or free some up.” Count copy is unchanged
- `available?` raises `ArgumentError` for 0, a negative integer, a float, a string, or nil. `available?` and `available?(1)` stay valid
- No extra migrations

## [0.8.8] - 2026-09-30

### Added
- `config.usage_costs` maps a usage key to the credits one unit costs
- `RecordingStudioStripe.usage_cost` returns that rate. An unknown key raises `ArgumentError`
- `Billing#spend_usage`, `Billing#usage_cost`, and `Billing#usage_available?`, with the same methods on `Billing::Line`
- A weighted spend stores `usage_key`, `source_quantity`, and `credit_rate` on the usage row. `quantity` stays the credits deducted

### Upgrade notes
- Copy the new migration with `bin/rails generate recording_studio_stripe:migrations`, then run `bin/rails db:migrate`
- Add a `credits` meter in `config.meters` and set `included_credits` on each plan Price that sells credits
- A credit pack stays a one-time allowance Price. Set `meter` to `credits` and `allowance` to the pack size
- `spend` and `record` stay the same when no usage source is passed. Passing `usage_key`, `source_quantity`, or `credit_rate` on a meter other than `credits` raises `ArgumentError`
- When more than one live plan holds credits, call `billing.line`. `billing.spend_usage` raises `AmbiguousSubscriptionLine` instead of picking a plan
- When more than one subscription type is configured and no live plan holds credits, `billing.spend_usage` raises `SubscriptionLineRequired`. It does not pool line-scoped packs into an untyped balance
- An idempotency key is unique for the workspace root. Use a fresh request id for each billable operation. Reusing a key across lines or events returns the original usage row

## [0.8.7] - 2026-09-25

### Added
- `week` is a recurring Price interval beside `month` and `year`. One Price per Product per interval
- `Product#weekly_price` and `Product#price_for` pick the card and the sort for that interval
- Weekly pill on plan cards when that group has a weekly Price. `PlanIntervals#hrefs_for` adds `weekly_href`
- `stripe_plan_intervals` lists the intervals that have a Price. Pass `intervals:` on `PlansComponent` to limit that list
- Admin new Price can be Week. The Prices list can filter on `week`

### Changed
- A weekly card amount is `$9/wk`, flush against the amount, same as `/mo` and `/yr`
- Same Product: week to month to year is an upgrade. The shorter interval is a downgrade
- Across Products, a blank rank compares a monthly equivalent. Weekly amount times 52 divided by 12. Yearly amount divided by 12
- A local checkout on a weekly Price ends the period one week out
- `CreatePrice` accepts week, month, year, or a blank one-time interval
- An interval pill shows only when that group has a Price for it. The card row includes only Products that have that Price
- When that interval has no Price, cards use the first offered interval. An `intervals:` limit that matches nothing leaves the grid empty

### Upgrade notes
- No extra migrations. Existing month and year Prices stay as they are
- Hosts that replaced `PlansComponent` pills should call `stripe_plan_intervals(products)` and show a pill only for an interval in that list, and only when its href is set. Pass `intervals:` to keep a page on month and year, or on week alone
- The plans grid drops a Product that has no Price for the interval on screen. `PlanCardComponent` still says "No week Price yet" when a host renders that card directly
- A requested interval with no Price in the offered list falls back to the first interval that has one. Pass `intervals:` when that fallback should stay inside a shorter list
- Hosts that replaced `PlanCardComponent` should use `product.price_for(interval)` and `/wk` for a week Price
- Same-product interval order is week, then month, then year
- `CreatePrice` rejects any other interval. A webhook upsert still stores the interval Stripe sends
- Trials are unchanged. `trial_period_days` stays in days, including on a weekly Price
- The default page subtitle stays “Monthly or yearly. You can switch later.” Pass `subtitle:` on `PlansComponent` when you sell weekly

## [0.8.6] - 2026-09-21

### Added
- Optional subtitle under the plan name on a pricing card. Staff set it next to the name. It stays in local `plan_card` metadata. `Product#card_subtitle` reads it

### Changed
- Plan card prices sit above the button, at the page-title h2 size, with `/mo` or `/yr`, and a little space above the badge and below the amount
- A trial card strikes the plan price with its interval (`$29/mo`), shows the trial amount, a space, then the word trial (`$1 trial`), and adds a duration badge such as 14 day trial or 1 month trial
- That card's button says Try now. Upgrade, Downgrade, and Current plan stay when the workspace is already on a plan in that group

### Upgrade notes
- No extra migrations
- Hosts that replaced `PlanCardComponent` should move the price into the footer, above the button
- Hosts that replaced `PlanCardComponent` should strike the plan amount with `/mo` or `/yr`, show `product.trial.amount_label` followed by the word trial, and add a `product.trial.duration_label` badge when a trial is offered and that group has no live plan
- The trial button is Try now. `Trial#checkout_label` returns that. Plan changes still say Upgrade or Downgrade
- Hosts that replaced `PlanCardComponent` can pass `product.card_subtitle` as the title subtitle. A missing Price still uses that slot for "No month Price yet" or "No year Price yet"

## [0.8.5] - 2026-09-18

### Added
- Optional paid or $0 trial on a plan Product through `RecordingStudioStripe::Trial`
- `AssignTrial` writes trial metadata and a one-time `kind=trial_fee` Price on that Product
- Checkout sends `trial_period_days`, the fee line item when the amount is above 0, and `payment_method_collection: always` when the group has no live plan
- Dummy Pro seeds a $1, 14-day trial

### Changed
- Checkout webhooks persist Stripe's subscription status, including `trialing`
- Plan cards say Try for $1, or Start trial when the amount is 0, when a trial is offered and there is no live plan
- Billing trial subtitle names the end date and the plan price that starts after
- Admin plan new and edit have a Paid trial section

### Upgrade notes
- No extra migrations
- Set Trial days and Trial amount in cents on a plan Product. Empty days means no trial. 0 cents is a free trial on the same path
- Hosts that replaced `PlanCardComponent` should use `product.trial.checkout_label` when `product.trial.offered?` and there is no live plan in that group
- Hosts that replaced billing copy should name the trial end date and that the plan price starts after
- `invoice.paid` still only moves `past_due` to `active`. Trial end still comes from `customer.subscription.updated`
- `UpsertProduct` keeps local trial metadata when Stripe omits those keys. Create and Update send `trial_days` and `trial_unit_amount` on Stripe Product metadata

## [0.8.4] - 2026-09-18

### Added
- Customer usage page at `/billing/usage` for standing caps and period meters
- `UsageComponent` so hosts can render that block on their own screen
- `config.usage_path` (defaults to `{mount_path}/usage`)

### Changed
- `/billing` is the money page. Caps and meters live on usage
- HTML `MeterLimitReached` redirects to usage, not billing
- Dummy sidebar has Usage
- Usage cards are one full-width row. Cap copy is `used/included` above the bar
- Usage does not title each live plan group (no Studio usage heading)
- A meter that mixes plan include and extra packs has a Breakdown dropdown for that sum
- Billing See usage only when a live plan has recorded cap or meter use
- Billing no longer titles each live plan with the group name
- Live plan badge is Current in the success colour. The type badge sits after it when more than one type is configured
- Signed-in `/plans` is titled Pricing, centered like public `/pricing`
- Cheaper plan changes say Downgrade, not Switch at renewal
- Studio and Inbox section titles only appear when more than one plan type has Products

### Upgrade notes
- No extra migrations
- Usage moved off `/billing` to `/billing/usage`
- Hosts that replaced `billing/show` should drop the meter and cap cards, or render `UsageComponent`
- Hosts that replaced `billing/show` should hide See usage until a live plan has recorded cap or meter use
- Hosts that replaced `CurrentPlanComponent` should show Current (success) instead of Active (primary), and put the type badge after status only when more than one subscription type is configured
- Hosts that replaced `LimitCardComponent` should put `used/included` above the bar
- Hosts that replaced `UsageComponent` should render one full-width card per metric, with no group heading
- Hosts that replaced `MeterCardComponent` should show Breakdown when included and purchased are both positive
- Set `config.usage_path` if usage is not `{mount_path}/usage`
- HTML meter-limit redirects go to usage
- Dummy sidebar Billing is not current on `/billing/usage`
- Hosts that replaced `plans/index` should title the page Pricing and pass `align: :center`
- Hosts that replaced `PlanCardComponent` or `PlanChange` should label a cheaper plan Downgrade
- Hosts that replaced billing empty or dummy home should say See pricing

## [0.8.3] - 2026-09-18

### Added
- Manage billing on Stripe uses the gem's `:stripe` Flatpack button style
- `recording_studio_stripe/button` paints that style with Stripe blurple (`#635bff`) and navy hover (`#0a2540`)

### Changed
- Dummy Flatpack pin is `v0.1.189` so `register_style` is available

### Upgrade notes
- Hosts need Flatpack 0.1.189 or newer for `register_style`
- The billing view loads `recording_studio_stripe/button` through `content_for :head`
- If the host layout does not yield `:head`, link that stylesheet after Flatpack
- Update card, Cancel, Change plan, and See plans stay on their current styles
- No extra migrations

## [0.8.2] - 2026-09-16

### Added
- Cancel at period end opens a confirmation page that names the plan and the end date
- Stay on the current plan clears a scheduled downgrade
- Billing shows a wait alert for extra-pack return and for an incomplete Checkout

### Changed
- `past_due` and `trialing` use their own badges. Past due offers Update card
- Plan-change secondary is Never mind. Billing Cancel still ends the plan
- Billing no longer lists extra packs

### Upgrade notes
- No extra migrations
- A `past_due` plan still counts as subscribed. Paywalls and caps stay on until Stripe cancels
- The plan card Cancel control is now a GET to `subscription_cancel_confirm_path`. POST `subscription/cancel` still ends the plan
- Hosts that replaced `CurrentPlanComponent` should show Past due / Trial / Update card / Stay on {plan}, and send Cancel through the confirm page
- Plan-change Confirm secondary is Never mind, not Cancel
- Default `/billing` no longer renders extra packs. `AllowanceCardComponent` and POST `allowances` still work if a host puts them on their own screen

## [0.8.1] - 2026-09-09

### Added
- Plan cards list ticked paywalls as well as standing caps and included usage
- Optional `icon` and `plan_line` on limit, meter, and paywall config for that card copy
- Optional Product `plan_card` metadata to hide, reorder, or add a display-only line

### Fixed
- Billing, plans, and plan-change set Close to the host home. The back chevron still uses browser history, which can loop or go nowhere when those pages are a mount

### Changed
- Dummy home uses Flatpack `SidebarLayout`. Plans and billing stay on default layout as mount slices; Close still returns to that home
- Public pricing centers the page title and subtitle with the cards
- Plan group names (Studio, Inbox) only show when more than one type has Products
- Plan cards sort cheapest first for the interval on the page
- Dummy catalogue has three Studio plans and three Inbox plans, each with month and year
- Plan cards use a Flatpack list with an icon on each line
- Plan cards in a group share height. The action sits in the Flatpack card footer. The row is a Flatpack Grid that stretches
- Admin plan edit names the plan, groups features with caps, and puts pricing-card lines in a disclosure

### Upgrade notes
- No extra migrations
- Dummy’s default layout passes `page_nav_anchor_url` as Flatpack `anchor_href`. Hosts that copied an older layout still passing `anchor_url` should do the same or Close stays hidden
- Dummy home is a host shell. Hosts pick their own chrome; this is not a gem layout change
- A host with one subscription type no longer sees that type name above the cards. Configure a second type with Products if the heading should stay
- Plan cards now sort by Price, cheapest first, for the interval on the page. They are not alphabetical by Product name
- Cards now list paywalls ticked on the Product. Hosts that relied on cards never showing those features will see them
- Optional `icon` and `plan_line` on `config.limits`, `config.meters`, and `config.paywalls`. Omit them to keep today’s default copy
- Optional `metadata["plan_card"]` (`hide`, `order`, `extras`) stays local. It is not sent to Stripe
- Hosts that replaced `PlanCardComponent` should put Choose, Upgrade, and Current in the card footer so cards in a group share height
- Admin Edit Product is now Edit with the plan name. Save is Save. Pricing-card hide, order, and extra lines sit in a disclosure. Extra lines no longer ask for a key on the form

## [0.8.0] - 2026-09-08

### Added
- Upgrade and plan switch open a confirmation page that names the new price, the current price, and when the change takes effect

### Changed
- Plan cards link to that confirmation page. Checkout for a group that already has a live plan redirects there instead of applying immediately
- The confirmation back-out button is Cancel

### Upgrade notes
- No extra migrations
- Hosts that replaced `PlanCardComponent` should send Upgrade and Switch at renewal to `subscription_change_path` instead of PATCHing `subscription_path` from the card
- PATCH `subscription_path` still applies the change. That is the confirm button

## [0.7.0] - 2026-09-07

### Added
- Recurring Checkout reserves an incomplete local row under an advisory lock so two first Checkouts in the same group cannot mint two Stripe Subscriptions
- `checkout.session.async_payment_succeeded` fulfils a paid Checkout
- Usage and allowance rows store `subscription_type` so Studio and Inbox meters no longer share one pool
- `config.authenticate` runs only when Accessible is not loaded. Missing both fails closed
- `Meter.fetch` raises for unknown names. `Meter.named` finds only

### Changed
- Checkout, extra packs, plan change, cancel, resume, and the Stripe portal require Accessible `:admin` on the workspace
- `checkout.session.completed` fulfils only when `payment_status` is `paid` or `no_payment_required`
- Stripe upgrades use `payment_behavior: error_if_incomplete` and wait for the webhook before changing the local Price
- Subscription webhooks ignore an event whose `created` is older than the row already applied
- `RecordNotUnique` is a duplicate only for webhook event ids. Other unique failures raise
- Recurring Checkout idempotency keys are unique per attempt
- `automatic_tax` also sends `customer_update: { address: "auto" }`
- Plan change and webhook item lookup match the current Price, not always the first item
- Downgrade schedules copy every current item and quantity, and keep phase discounts
- Local `sub_local_*` ids are minted only in local mode
- Standing caps also run on parent or root moves, and only under a `:stripe` root
- Usage idempotency keys are unique per workspace. Lookups and retries are scoped to that root
- Allowance packs bought earlier in the calendar month still count after a mid-month subscribe
- Webhook rows store event id, type, created, and object id. They do not store the full Stripe object
- Cancel and resume without `subscription_type` raise when more than one live plan exists
- Edit Price can clear included usage. Create Price rejects a nonnumeric amount
- Admin uses `current_actor_method` and Admin screen URLs from the Admin mount path
- Plan cards no longer say unlimited. Billing empty copy says usage still counts. Meter bars stay default when nothing is included

### Upgrade notes
- Copy the new migration with `bin/rails generate recording_studio_stripe:migrations` then `bin/rails db:migrate`
- Grant `:admin` on the workspace for anyone who should pay, change plan, cancel, or open the Stripe portal. `:edit` can still read `/plans` and `/billing`
- Set `config.current_actor` and `config.current_root_recording` if the host does not use `current_user` / `current_root_recording`
- `draw_recording_studio_stripe at:` is the mount path. Setting `config.mount_path` first is overwritten by that helper
- Do not deploy local mode. Unsigned webhooks are accepted only when Stripe keys and client are both absent
- `Meter.named("x")` no longer creates a row. Call `Meter.sync_from_config!` or Admin first
- Hosts that recorded usage with a global idempotency key keep those rows. New writes are unique per workspace
- Recording Studio core still swallows `before_record` errors. Standing caps still gate on `Recording` `before_create`, restore, and move

## [0.6.0] - 2026-09-07

### Added
- `account.billing.meter(:ai_tokens).spend(n)` checks `available?` then records. `record` still writes the fact even when over
- `config.limit_reached_path` for the HTML redirect when a standing cap is hit (default is `/plans`)
- `config.allow_promotion_codes` (default true) and `config.automatic_tax` (default false) on Checkout
- Admin Edit Price for included usage and allowance metadata. Stripe keeps the amount
- `checkout.session.completed` now fulfils a plan Checkout. `/billing?checkout=ok` explains the wait if Stripe is still writing
- `invoice.paid` clears `past_due`. `invoice.payment_failed` marks `past_due`

### Changed
- Stripe webhook rows commit only after the handler applies. Missing catalogue or workspace returns 503 so Stripe retries
- Checkout for a live plan group calls `ChangePlan` instead of opening a second Stripe Subscription
- Plan changes read the Stripe subscription item id. They release an existing schedule, then create a schedule from the Subscription and update phases. Failed schedules no longer drop the cheaper price on immediately
- Admin Product save merges Stripe Product metadata instead of replacing it. Clearing a standing cap unsets that `limit_*` key on Stripe
- `EnsureCustomer` updates email when it changes
- `account.billing.meter(:ai_tokens)` uses the live plan that includes that meter, not the latest updated subscription
- Standing cap cards show used of included, including when over
- Dummy home is a workspace landing. Dummy `/pricing` passes the signed-in plan so Choose plan becomes Upgrade
- Recurring Checkout and Customer creates send Stripe idempotency keys. One-time pack Checkout uses a new key each attempt
- `spend` takes a Postgres lock and returns the existing row when the same idempotency key is retried
- Configured Stripe without `STRIPE_WEBHOOK_SECRET` rejects unsigned webhook bodies
- `invoice.paid` and `invoice.payment_failed` read `parent.subscription_details.subscription`, with a fallback to the older `subscription` field
- `checkout.session.completed` keeps period dates that a subscription webhook already wrote

### Upgrade notes
- Call `spend` before work that must not run over a meter. Keep `record` for logging what already happened
- Set `STRIPE_WEBHOOK_SECRET` whenever Stripe keys or a Stripe client are configured. Unsigned events only work in local mode
- Set `config.automatic_tax = true` only after Stripe Tax is on in the Dashboard
- Set `config.limit_reached_path` if your plans page is not `/plans`
- No extra migrations
- Recording Studio core still swallows `before_record` errors. This gem still gates standing caps on `Recording` `before_create`

## [0.5.0] - 2026-09-07

### Added
- Optional `config.limits` so a plan can cap how many of a recordable type exist under the workspace (not trashed)
- `account.billing.limit(:press_kits)` with `included`, `used`, `remaining`, `available?`, and `over?`
- Product metadata `limit_<name>` (Admin integer fields). Monthly and yearly of the same plan share the number
- Recording `before_create` / restore-from-trash gate that raises `RecordingStudioStripe::PlanLimitReached`
- HTML rescue redirects to `/plans` with a human flash. JSON is 403 `{ code: "plan_limit_reached" }`
- Plan cards and `/billing` show the standing cap next to meter usage
- Dummy Press kits: Starter 3, Pro 10. `/billing` shows the cap. `/press_kits` lists and adds them. A fourth create on Starter goes to `/plans`

### Upgrade notes
- Omit `config.limits` and nothing changes. No extra Stripe gem migrations
- To cap a type, set `config.limits` and the count on each plan Product in Admin (`limit_press_kits` metadata)
- `subscription_type` on a limit is optional: a matching plan group name wins, otherwise the first group
- Missing or 0 means none on that plan. Downgrades do not delete extras; `over?` is true until someone archives
- Do not `record` meter usage for these caps. Accessible stays access. This is billing
- Dummy hosts need a `press_kits` table (dummy migration) and `PressKit` on `config.recordable_types`

## [0.4.0] - 2026-09-03

### Added
- Optional `config.subscription_types` so a workspace can hold one live plan per named group on the same Stripe Customer
- `account.billing.line(:press_kits)` for that group's subscription, meters, and paywalls
- `Catalog.plan_groups` and `PlansComponent` `groups:` so `/plans` can section cards by type
- Monthly and yearly pills sit under each plan group name, left aligned, above that group's cards. `PlanIntervals` keeps the other group's cadence in the URL
- Admin plan-group picker when types are configured
- Dummy Studio and Inbox catalogues so two live plans can be clicked in local mode

### Changed
- Checkout for an empty type adds a Stripe Subscription. A Product in a type you already have still upgrades now or downgrades at renewal
- Cancel and resume take `subscription_type` and leave other live plans alone
- `unlocked?` is true when any live plan Product opens that paywall
- Meters on a line use that line's Stripe period
- Existing Product and Subscription rows get type `plan`. If the host configures exactly one type, `AssignSubscriptionTypes` remaps `plan` to that key

### Upgrade notes
- Copy migrations with `bin/rails generate recording_studio_stripe:migrations` then `bin/rails db:migrate`
- Hosts that omit `config.subscription_types` keep one implied type (`plan`) and one live plan
- To sell more than one plan at once, set `config.subscription_types` and put each plan Product in a group in Admin
- Prefer `account.billing.line(:press_kits).subscription` and `account.billing.line(:press_kits).meter(:kits).remaining`. `account.billing.subscription` is still the latest live plan
- `account.billing.unlocked?(:export_csv)` stays the any-plan check. Use `billing.line(:press_kits).unlocked?(:export_csv)` when the paywall belongs to one group
- Re-run dummy seeds after upgrade so Inbox plans exist
- Hosts that render `PlansComponent` themselves should pass per-group `interval`, `monthly_href`, and `yearly_href` through `PlanIntervals`. A leftover page-level toggle still applies to groups that omit their own. `?interval=year` still sets every group

## [0.3.0] - 2026-09-02

First product cut of Recording Studio Stripe. The repo started as the addon template.

### Added
- Stripe Products, Prices, Customers, and Subscriptions projected locally on the workspace root
- Checkout for plans and one-time allowance packs
- Upgrade immediately (Stripe proration), downgrade at renewal, cancel at period end
- Usage remaining: included + purchased - usage
- Customer plans and billing pages in Flatpack on Recording Studio's default layout
- Recording Studio Admin section for Products, Prices, Meters, Paywalls, Customers, and Subscriptions
- Stripe webhook intake that updates local state
- Dummy catalogue (Starter, Pro, token packs) so the host app can be clicked without keys
- Plan, billing, and pack cards keep title, copy, and actions in the card body
- Prices admin lists the Product name and filters by Product or interval
- `PlansComponent` renders the plan cards. `align: :left` for a billing page. `align: :center` for a public pricing page.
- Named paywalls: register names in `config.paywalls`, tick them on a plan Product, check with Accessible `authorized_action?`
- Manage billing on Stripe opens the Stripe Customer Portal for invoices and cards
- The billing portal button uses Flatpack’s `credit-card` Heroicon

### Changed
- Hosts register meters with `config.meters`. The gem writes those rows on boot. A plan Price sets included amounts per meter.
- Hosts register paywalls with `config.paywalls`. Staff tick them on a plan Product. Accessible `authorized_action?` is `:view` on the root plus that Product.
- `/plans` uses Flatpack pill buttons for monthly and yearly, so the joined segmented border is gone
- Dummy copies Recording Studio `default_layout` with `html data-theme="rounded"` so rounded tokens override `:root` on first paint
- The gem loads `ApplicationHelper` on host controllers so `PlansComponent` works outside the engine screens
- `/billing` puts the current plan in a two-column grid, with Active above the plan name in the primary badge
- Usage cards show percent used instead of remaining copy

### Upgrade notes
- Include `RecordingStudioStripe::Billable` on the workspace root. Do not put a Stripe customer on User.
- `draw_recording_studio_stripe` replaces a bare engine mount.
- Copy migrations with `bin/rails generate recording_studio_stripe:migrations`.
- Point Stripe webhooks at `/webhooks/stripe`.
- Tax stays in Stripe. Do not add a local tax engine.
- Set `config.meters` for extra counters. Plan Prices store included amounts as `included_<meter_name>`.
- Set `config.paywalls` for named plan features. Tick them on the Product in Admin. Check with `RecordingStudioAccessible.authorized_action?(action: :generate_image, recording: root)`. Copy migrations again so paywall tables exist.
- Render `RecordingStudioStripe::PlansComponent` on a host screen. Pass `align: :center` on a public page and `align: :left` on a signed-in billing page.
- Turn on the Customer Portal in the Stripe Dashboard. Manage billing on Stripe sends people there for invoices and cards. Do not copy those rows locally.

## [0.2.1] - 2026-09-01

Template environment work. See git history if you still have a copy from the gem template.

[Unreleased]: https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.39.2...HEAD
[0.39.2]: https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.39.1...v0.39.2
[0.39.1]: https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.39.0...v0.39.1
[0.39.0]: https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.38.1...v0.39.0
[0.38.1]: https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.38.0...v0.38.1
[0.38.0]: https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.37.0...v0.38.0
[0.37.0]: https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.36.1...v0.37.0
[0.36.1]: https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.36.0...v0.36.1
[0.36.0]: https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.35.0...v0.36.0
[0.35.0]: https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.34.0...v0.35.0
[0.34.0]: https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.33.1...v0.34.0
[0.33.1]: https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.33.0...v0.33.1
[0.33.0]: https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.32.0...v0.33.0
[0.32.0]: https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.31.0...v0.32.0
[0.31.0]: https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.30.1...v0.31.0
[0.30.1]: https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.30.0...v0.30.1
[0.30.0]: https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.29.1...v0.30.0
[0.29.1]: https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.29.0...v0.29.1
[0.29.0]: https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.28.0...v0.29.0
[0.28.0]: https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.27.0...v0.28.0
[0.27.0]: https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.26.0...v0.27.0
[0.26.0]: https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.25.1...v0.26.0
[0.25.1]: https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.25.0...v0.25.1
[0.25.0]: https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.24.1...v0.25.0
[0.24.1]: https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.23.2...v0.24.1
[0.23.2]: https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.23.1...v0.23.2
[0.23.1]: https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.23.0...v0.23.1
[0.23.0]: https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.22.0...v0.23.0
[0.22.0]: https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.21.0...v0.22.0
[0.21.0]: https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.20.0...v0.21.0
[0.20.0]: https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.19.0...v0.20.0
[0.19.0]: https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.18.0...v0.19.0
[0.18.0]: https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.17.1...v0.18.0
[0.17.1]: https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.17.0...v0.17.1
[0.17.0]: https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.16.0...v0.17.0
[0.16.0]: https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.15.0...v0.16.0
[0.15.0]: https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.14.0...v0.15.0
[0.14.0]: https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.13.0...v0.14.0
[0.13.0]: https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.12.1...v0.13.0
[0.12.1]: https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.12.0...v0.12.1
[0.12.0]: https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.11.0...v0.12.0
[0.11.0]: https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.10.0...v0.11.0
[0.10.0]: https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.9.0...v0.10.0
[0.9.0]: https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.8.9...v0.9.0
[0.8.9]: https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.8.8...v0.8.9
[0.8.8]: https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.8.7...v0.8.8
[0.8.7]: https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.8.6...v0.8.7
[0.8.6]: https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.8.5...v0.8.6
[0.8.5]: https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.8.4...v0.8.5
[0.8.4]: https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.8.3...v0.8.4
[0.8.3]: https://github.com/bowerbird-app/RecordingStudio_stripe/compare/v0.8.2...v0.8.3
[0.8.2]: https://github.com/bowerbird-app/RecordingStudio_stripe/releases/tag/v0.8.2
[0.8.1]: https://github.com/bowerbird-app/RecordingStudio_stripe/releases/tag/v0.8.1
[0.8.0]: https://github.com/bowerbird-app/RecordingStudio_stripe/releases/tag/v0.8.0
[0.7.0]: https://github.com/bowerbird-app/RecordingStudio_stripe/releases/tag/v0.7.0
[0.6.0]: https://github.com/bowerbird-app/RecordingStudio_stripe/releases/tag/v0.6.0
[0.5.0]: https://github.com/bowerbird-app/RecordingStudio_stripe/releases/tag/v0.5.0
[0.4.0]: https://github.com/bowerbird-app/RecordingStudio_stripe/releases/tag/v0.4.0
[0.3.0]: https://github.com/bowerbird-app/RecordingStudio_stripe/releases/tag/v0.3.0
[0.2.1]: https://github.com/bowerbird-app/RecordingStudio_stripe/releases/tag/v0.2.1
