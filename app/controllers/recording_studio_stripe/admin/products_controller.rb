# frozen_string_literal: true

module RecordingStudioStripe
  module Admin
    class ProductsController < BaseController
      include LinkForm
      include ProductMeterParams
      include ProductPreview

      helper_method :linking_stripe?, :stripe_product_options

      def new
        prepare_form
        return unless linking_stripe?

        params[:stripe_id].present? ? assign_link_choice : load_stripe_products
      end

      def create
        product = if linking_stripe?
                    LinkProduct.call(stripe_id: params[:stripe_id], kind: params[:kind].presence, **product_attrs)
                  else
                    CreateProduct.call(name: params.require(:name), kind: params.require(:kind), **product_attrs)
                  end
        redirect_to admin_screen_url("products"), notice: created_notice(product)
      rescue AlreadyLinked, InvalidPrice, ActiveRecord::RecordInvalid, Stripe::StripeError => e
        flash.now[:alert] = e.message
        prepare_form
        remember_link_choice if linking_stripe?
        render :new, status: :unprocessable_entity
      end

      def edit
        @product = Product.find(params[:id])
        if @product.complimentary?
          redirect_to edit_admin_complimentary_plan_path(@product)
          return
        end

        @selected_paywall_names = @product.paywalls.map(&:name)
        @listed = @product.listed?
      end

      def update
        @product = Product.find(params[:id])
        UpdateProduct.call(
          product: @product,
          name: params.require(:name),
          **product_attrs
        )
        # rubocop:disable Style/FormatStringToken -- I18n %{name} token
        redirect_to admin_screen_url("products"),
                    notice: Copy.t("admin.notices.product_saved",
                                   name: @product.name,
                                   default: "%{name} is saved.")
        # rubocop:enable Style/FormatStringToken
      rescue InvalidPrice, ActiveRecord::RecordInvalid, ComplimentaryPlan, Stripe::StripeError => e
        flash.now[:alert] = e.message
        @selected_paywall_names = Array(params[:paywall_names])
        @listed = listed_from_params?
        render :edit, status: :unprocessable_entity
      end

      def sync
        product = Product.find(params[:id])
        if product.complimentary?
          redirect_to admin_screen_url("products"), alert: Copy.t("alerts.complimentary_no_stripe")
          return
        end

        SyncProduct.call(product: product)
        redirect_to admin_screen_url("products"), notice: synced_notice(product)
      rescue InvalidPrice, ActiveRecord::RecordInvalid, Stripe::StripeError => e
        redirect_to edit_admin_product_path(product), alert: e.message
      end

      private

      def linking_stripe?
        !RecordingStudioStripe.configuration.local_mode?
      end

      def stripe_product_options
        Array(@stripe_products).map { |product| [product[:label], product[:stripe_id]] }
      end

      def prepare_form
        @kind = params[:kind].presence_in(Product::KINDS) || "plan"
        @selected_paywall_names = Array(params[:paywall_names])
        @listed = listed_from_params?
      end

      def load_stripe_products
        @stripe_products = StripeCatalog.unlinked_active_products
      rescue Stripe::StripeError => e
        @stripe_products = []
        flash.now[:alert] = e.message
      end

      def listed_from_params?
        ActiveModel::Type::Boolean.new.cast(params[:listed]) == true
      end

      def created_notice(product)
        if linking_stripe?
          # rubocop:disable Style/FormatStringToken -- I18n %{name} token
          Copy.t("admin.notices.product_linked", name: product.name, default: "Linked %{name}.")
          # rubocop:enable Style/FormatStringToken
        else
          # rubocop:disable Style/FormatStringToken -- I18n %{name} token
          Copy.t("admin.notices.product_on_catalogue", name: product.name, default: "%{name} is on the catalogue.")
          # rubocop:enable Style/FormatStringToken
        end
      end

      def synced_notice(product)
        # rubocop:disable Style/FormatStringToken -- I18n %{name} token
        Copy.t("admin.notices.product_synced", name: product.name, default: "%{name} is synced from Stripe.")
        # rubocop:enable Style/FormatStringToken
      end

      def product_attrs
        {
          description: params[:description],
          paywall_names: Array(params[:paywall_names]),
          subscription_type: params[:subscription_type],
          limits: product_limits,
          included: product_included,
          resets: product_resets,
          plan_card: product_plan_card,
          trial_days: params[:trial_days],
          trial_unit_amount: params[:trial_unit_amount],
          listed: listed_from_params?
        }
      end

      def product_limits
        return {} unless Limits.configured?
        return {} unless params[:limits]

        LimitParams.call(params.require(:limits).permit(*Limits.keys), units: limit_unit_params)
      end

      def limit_unit_params
        return {} unless params[:limit_units]

        params.require(:limit_units).permit(*Limits.keys).to_h
      end

      def product_plan_card
        return unless params[:plan_card]

        raw = params.require(:plan_card).permit(:order, :title, :subtitle, hide: [], extras: %i[key text icon])
        {
          "hide" => Array(raw[:hide]).reject(&:blank?),
          "order" => plan_card_order(raw[:order]),
          "extras" => plan_card_extras(raw[:extras]),
          "title" => raw[:title],
          "subtitle" => raw[:subtitle]
        }
      end

      def plan_card_order(value)
        rows = value.is_a?(Array) ? value : value.to_s.split(/\r?\n/)
        rows.map(&:strip).reject(&:blank?)
      end

      def plan_card_extras(raw)
        rows = case raw
               when ActionController::Parameters, Hash
                 raw.to_h.values
               else
                 Array(raw)
               end
        rows.filter_map do |extra|
          row = extra.to_h.stringify_keys
          text = row["text"].to_s.strip
          next if text.blank?

          {
            "key" => row["key"].to_s.strip.presence || text.parameterize(separator: "_"),
            "text" => text,
            "icon" => row["icon"].to_s.strip.presence
          }.compact
        end
      end
    end
  end
end
