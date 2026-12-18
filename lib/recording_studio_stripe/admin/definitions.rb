# frozen_string_literal: true

module RecordingStudioStripe
  module Admin
    module Definitions
      module_function

      def ensure!
        return if defined?(StripeSection)

        stripe_section
        products_screen
        prices_screen
        gates_screen
        credit_rates_screen
        meters_screen
        paywalls_screen
        customers_screen
        subscriptions_screen
        widgets
      end

      # rubocop:disable Metrics/AbcSize, Metrics/MethodLength
      def stripe_section
        klass = Class.new(RecordingStudioAdmin::Section)
        klass.key "stripe"
        klass.icon :credit_card
        # Titles/links resolve via evaluate/resolve at render. Subtitles stay English
        # literals — Admin search reads screen_definition.subtitle raw.
        klass.title { Copy.t("admin.definitions.section.title", default: "Stripe") }
        klass.subtitle "Products, Prices, gates, and who is paying"
        klass.blast_radius :site
        klass.link :products,
                   text: ->(_context) { Copy.t("admin.definitions.section.link_products", default: "Products") },
                   url: ->(context) { context.admin_screen_path("products") }
        klass.link :prices,
                   text: ->(_context) { Copy.t("admin.definitions.section.link_prices", default: "Prices") },
                   url: ->(context) { context.admin_screen_path("prices") }
        klass.link :gates,
                   text: ->(_context) { Copy.t("admin.definitions.section.link_gates", default: "Gates") },
                   url: ->(context) { context.admin_screen_path("gates") }
        klass.link :credit_rates,
                   text: ->(_context) { Copy.t("admin.definitions.section.link_credit_rates", default: "Cents per credit") }, # rubocop:disable Layout/LineLength
                   url: ->(context) { context.admin_screen_path("credit_rates") }
        klass.link :meters,
                   text: ->(_context) { Copy.t("admin.definitions.section.link_meters", default: "Meters") },
                   url: ->(context) { context.admin_screen_path("meters") }
        klass.link :paywalls,
                   text: ->(_context) { Copy.t("admin.definitions.section.link_paywalls", default: "Paywalls") },
                   url: ->(context) { context.admin_screen_path("paywalls") }
        klass.link :customers,
                   text: ->(_context) { Copy.t("admin.definitions.section.link_customers", default: "Customers") },
                   url: ->(context) { context.admin_screen_path("customers") }
        klass.link :subscriptions,
                   text: ->(_context) { Copy.t("admin.definitions.section.link_subscriptions", default: "Subscriptions") }, # rubocop:disable Layout/LineLength
                   url: ->(context) { context.admin_screen_path("subscriptions") }
        klass.widget "widgets.stripe.past_due", view_variant: :compact
        klass.widget "widgets.stripe.active_subscriptions", view_variant: :compact
        RecordingStudioStripe::Admin::Definitions.const_set(:StripeSection, klass)
      end
      # rubocop:enable Metrics/AbcSize, Metrics/MethodLength

      # rubocop:disable Metrics/AbcSize, Metrics/MethodLength, Metrics/PerceivedComplexity, Metrics/BlockLength
      def products_screen
        klass = Class.new(RecordingStudioAdmin::Screen)
        klass.key "products"
        klass.icon :cube
        klass.title { Copy.t("admin.definitions.products.title", default: "Products") }
        klass.subtitle "One Product per plan. Extra packs are Products too."
        klass.blast_radius :site
        klass.query { |_context| RecordingStudioStripe::Product.includes(:paywalls).order(:name) }
        klass.button :new_product,
                     text: lambda { |_context|
                       if RecordingStudioStripe.configuration.local_mode?
                         Copy.t("admin.definitions.products.new_button", default: "New Product")
                       else
                         Copy.t("admin.definitions.products.link_button", default: "Link Stripe Product")
                       end
                     },
                     url: ->(_context) { "#{RecordingStudioStripe.configuration.mount_path}/admin/products/new" },
                     visible_if: ->(context) { CatalogueAccess.write_allowed?(context) }
        klass.button :new_complimentary,
                     text: lambda { |_context|
                       Copy.t("admin.definitions.products.new_complimentary", default: "New Complimentary Plan")
                     },
                     url: lambda { |_context|
                       "#{RecordingStudioStripe.configuration.mount_path}/admin/complimentary_plans/new"
                     },
                     visible_if: ->(context) { CatalogueAccess.write_allowed?(context) }
        klass.table do
          column :name
          column :kind
          column :plan_group,
                 title: "Plan group",
                 sortable: false,
                 value: ->(row, _context) { row.plan? ? row.subscription_type_label : "—" }
          column :opens,
                 title: "Opens",
                 sortable: false,
                 value: ->(row, _context) { row.opens_labels.join(", ").presence || "—" }
          column :visibility,
                 title: "Visibility",
                 sortable: false,
                 value: ->(row, _context) { row.visibility_label }
          column :stripe_id
          action :edit,
                 text: ->(_row, _context) { Copy.t("admin.definitions.products.edit", default: "Edit") },
                 url: lambda { |row, _context|
                   mount = RecordingStudioStripe.configuration.mount_path
                   if row.complimentary?
                     "#{mount}/admin/complimentary_plans/#{row.id}/edit"
                   else
                     "#{mount}/admin/products/#{row.id}/edit"
                   end
                 },
                 visible_if: ->(_row, context) { CatalogueAccess.write_allowed?(context) }
          action :sync,
                 text: ->(_row, _context) { Copy.t("admin.definitions.products.sync", default: "Sync from Stripe") },
                 url: lambda { |row, _context|
                   "#{RecordingStudioStripe.configuration.mount_path}/admin/products/#{row.id}/sync"
                 },
                 method: :post,
                 visible_if: lambda { |row, context|
                   CatalogueAccess.write_allowed?(context) &&
                     !row.complimentary? &&
                     !RecordingStudioStripe.configuration.local_mode?
                 }
          action :add_price,
                 text: ->(_row, _context) { Copy.t("admin.definitions.products.add_price", default: "Add Price") },
                 url: lambda { |row, _context|
                   "#{RecordingStudioStripe.configuration.mount_path}/admin/prices/new?product_id=#{row.id}"
                 },
                 visible_if: lambda { |row, context|
                   CatalogueAccess.write_allowed?(context) &&
                     !row.complimentary? &&
                     RecordingStudioStripe.configuration.local_mode?
                 }
        end
        RecordingStudioStripe::Admin::Definitions.const_set(:ProductsScreen, klass)
      end
      # rubocop:enable Metrics/AbcSize, Metrics/MethodLength, Metrics/PerceivedComplexity, Metrics/BlockLength

      # rubocop:disable Metrics/AbcSize
      def prices_screen
        klass = Class.new(RecordingStudioAdmin::Screen)
        klass.key "prices"
        klass.icon :banknotes
        klass.title { Copy.t("admin.definitions.prices.title", default: "Prices") }
        klass.subtitle "Weekly, monthly, yearly, and one-time Prices, grouped under a Product"
        klass.blast_radius :site
        klass.query { |_context| RecordingStudioStripe::Admin::Definitions.prices_relation }
        klass.filter :product,
                     options: -> { RecordingStudioStripe::Product.order(:name).pluck(:name) },
                     apply: lambda { |relation, value, _context|
                       relation.where(recording_studio_stripe_products: { name: value })
                     }
        klass.filter :interval, options: %w[week month year]
        klass.table do
          column :product, sortable: false, value: ->(row, _context) { row.product.name }
          column :interval
          column :unit_amount
          column :currency
          column :active
          column :stripe_id
          action :edit,
                 text: ->(_row, _context) { Copy.t("admin.definitions.prices.edit", default: "Edit") },
                 url: lambda { |row, _context|
                   "#{RecordingStudioStripe.configuration.mount_path}/admin/prices/#{row.id}/edit"
                 },
                 visible_if: ->(_row, context) { CatalogueAccess.write_allowed?(context) }
        end
        RecordingStudioStripe::Admin::Definitions.const_set(:PricesScreen, klass)
      end
      # rubocop:enable Metrics/AbcSize

      def prices_relation
        RecordingStudioStripe::Price.includes(:product).joins(:product).merge(
          RecordingStudioStripe::Product.order(:name)
        ).order(:interval, :unit_amount)
      end

      def credit_rates_screen
        klass = Class.new(RecordingStudioAdmin::Screen)
        klass.key "credit_rates"
        klass.icon :banknotes
        klass.title { Copy.t("admin.definitions.credit_rates.title", default: "Cents per credit") }
        klass.subtitle "Before tax and coupons. A plan price assumes the whole price is for credits."
        klass.blast_radius :site
        klass.query { |_context| RecordingStudioStripe::CreditRates.rows }
        klass.table do
          title ""
          column :product_name, title: "Product", sortable: false
          column :kind, sortable: false
          column :interval, sortable: false
          column :currency, sortable: false
          column :unit_amount, title: "Amount in cents", sortable: false
          column :credits, sortable: false
          column :cents_label, title: "Cents per credit", sortable: false
          column :cheapest_label, title: "Cheapest", sortable: false
          column :note, sortable: false
        end
        RecordingStudioStripe::Admin::Definitions.const_set(:CreditRatesScreen, klass)
      end

      def gates_screen
        klass = Class.new(RecordingStudioAdmin::Screen)
        klass.key "gates"
        klass.icon :flag
        klass.title { Copy.t("admin.definitions.gates.title", default: "Gates") }
        klass.subtitle "Declared paywalls, limits, and meters. Plan numbers stay on Products and Prices."
        klass.blast_radius :site
        klass.query { |_context| RecordingStudioStripe::GateCatalog.rows }
        klass.table do
          title ""
          column :kind, sortable: false
          column :name, title: "Key", sortable: false
          column :label, sortable: false
          column :aggregation_label, title: "Aggregation", sortable: false
          column :plans, sortable: false
        end
        RecordingStudioStripe::Admin::Definitions.const_set(:GatesScreen, klass)
      end

      def meters_screen
        klass = Class.new(RecordingStudioAdmin::Screen)
        klass.key "meters"
        klass.icon :chart_bar
        klass.title { Copy.t("admin.definitions.meters.title", default: "Meters") }
        klass.subtitle "Named usage counters the app records against"
        klass.blast_radius :site
        klass.query { |_context| RecordingStudioStripe::Meter.order(:name) }
        klass.table do
          column :name
          column :label
        end
        RecordingStudioStripe::Admin::Definitions.const_set(:MetersScreen, klass)
      end

      def paywalls_screen
        klass = Class.new(RecordingStudioAdmin::Screen)
        klass.key "paywalls"
        klass.icon :lock_closed
        klass.title { Copy.t("admin.definitions.paywalls.title", default: "Paywalls") }
        klass.subtitle "Named things a plan can open. Tick them on the Product."
        klass.blast_radius :site
        klass.query { |_context| RecordingStudioStripe::Paywall.order(:name) }
        klass.table do
          column :name
          column :label
        end
        RecordingStudioStripe::Admin::Definitions.const_set(:PaywallsScreen, klass)
      end

      def customers_screen
        klass = Class.new(RecordingStudioAdmin::Screen)
        klass.key "customers"
        klass.icon :users
        klass.title { Copy.t("admin.definitions.customers.title", default: "Customers") }
        klass.subtitle "Stripe Customers tied to a workspace"
        klass.blast_radius :site
        klass.query { |_context| RecordingStudioStripe::Customer.order(created_at: :desc) }
        klass.table do
          column :stripe_id
          column :email
          column :root_recording_id
        end
        RecordingStudioStripe::Admin::Definitions.const_set(:CustomersScreen, klass)
      end

      # rubocop:disable Metrics/AbcSize, Metrics/MethodLength
      def subscriptions_screen
        klass = Class.new(RecordingStudioAdmin::Screen)
        klass.key "subscriptions"
        klass.icon :arrow_path
        klass.title { Copy.t("admin.definitions.subscriptions.title", default: "Subscriptions") }
        klass.subtitle "Paid plans and complimentary plans"
        klass.blast_radius :site
        klass.query do |_context|
          RecordingStudioStripe::Subscription.includes(:customer, price: :product).order(updated_at: :desc)
        end
        klass.button :grant_complimentary,
                     text: lambda { |_context|
                       Copy.t("admin.definitions.subscriptions.grant", default: "Grant Complimentary Plan")
                     },
                     url: lambda { |_context|
                       "#{RecordingStudioStripe.configuration.mount_path}/admin/complimentary_grants/new"
                     },
                     visible_if: ->(context) { CatalogueAccess.write_allowed?(context) }
        klass.table do
          column :plan,
                 title: "Plan",
                 sortable: false,
                 value: ->(row, _context) { row.price&.product&.name || "—" }
          column :stripe_id
          column :subscription_type,
                 title: "Plan group",
                 sortable: false,
                 value: ->(row, _context) { row.subscription_type_label }
          column :status
          column :billing,
                 title: "Billing",
                 sortable: false,
                 value: ->(row, _context) { row.complimentary? ? "Complimentary" : "Stripe" }
          column :cancel_at_period_end
          column :current_period_end
          action :revoke,
                 text: ->(_row, _context) { Copy.t("admin.definitions.subscriptions.revoke", default: "Revoke") },
                 url: lambda { |row, _context|
                   "#{RecordingStudioStripe.configuration.mount_path}/admin/subscriptions/#{row.id}/revoke"
                 },
                 method: :post,
                 visible_if: lambda { |row, context|
                   row.complimentary? && row.active? && CatalogueAccess.write_allowed?(context)
                 }
        end
        RecordingStudioStripe::Admin::Definitions.const_set(:SubscriptionsScreen, klass)
      end
      # rubocop:enable Metrics/AbcSize, Metrics/MethodLength

      # rubocop:disable Metrics/AbcSize, Metrics/MethodLength
      def widgets
        past_due = RecordingStudioAdmin::Widget.new("widgets.stripe.past_due") do
          type :number
          title { Copy.t("admin.definitions.widgets.past_due_title", default: "Past due") }
          info do
            Copy.t(
              "admin.definitions.widgets.past_due_info",
              default: "Subscriptions Stripe marked past_due. Someone probably needs a card update."
            )
          end
          blast_radius :site
          hide_change
          hide_period
          value { |_context| RecordingStudioStripe::Subscription.where(status: "past_due").count }
          link_to { |context| context.admin_screen_path("subscriptions") }
        end
        active = RecordingStudioAdmin::Widget.new("widgets.stripe.active_subscriptions") do
          type :number
          title { Copy.t("admin.definitions.widgets.active_title", default: "Active subscriptions") }
          info do
            Copy.t(
              "admin.definitions.widgets.active_info",
              default: "active and trialing. Past due is a separate card."
            )
          end
          blast_radius :site
          hide_change
          hide_period
          value { |_context| RecordingStudioStripe::Subscription.where(status: %w[active trialing]).count }
          link_to { |context| context.admin_screen_path("subscriptions") }
        end
        RecordingStudioStripe::Admin::Definitions.const_set(:PastDueWidget, past_due)
        RecordingStudioStripe::Admin::Definitions.const_set(:ActiveSubscriptionsWidget, active)
      end
      # rubocop:enable Metrics/AbcSize, Metrics/MethodLength
    end
  end
end
