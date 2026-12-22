# frozen_string_literal: true

module RecordingStudioStripe
  module Admin
    class PricesController < BaseController
      before_action :local_prices_only!, only: %i[new create]

      def new
        @product = Product.find(params[:product_id])
        return unless @product.complimentary?

        redirect_to admin_screen_url("products"), alert: Copy.t("alerts.complimentary_no_extra_price")
      end

      def create
        product = Product.find(params.require(:product_id))
        CreatePrice.call(
          product: product,
          unit_amount: params.require(:unit_amount),
          currency: params[:currency].presence || "usd",
          interval: params[:interval],
          metadata: price_metadata
        )
        redirect_to admin_screen_url("prices"),
                    notice: Copy.t("admin.notices.price_live", default: "Price is live.")
      rescue InvalidPrice, ActiveRecord::RecordInvalid, ComplimentaryPlan => e
        @product = Product.find_by(id: params[:product_id])
        flash.now[:alert] = e.message
        render :new, status: :unprocessable_entity
      end

      def edit
        @price = Price.find(params[:id])
        @product = @price.product
      end

      def update
        @price = Price.find(params[:id])
        @product = @price.product
        UpdatePrice.call(price: @price, metadata: price_metadata)
        redirect_to admin_screen_url("prices"),
                    notice: Copy.t("admin.notices.pack_saved",
                                   default: "Pack is saved.")
      rescue InvalidPrice, ActiveRecord::RecordInvalid, ComplimentaryPlan => e
        flash.now[:alert] = e.message
        render :edit, status: :unprocessable_entity
      end

      private

      def local_prices_only!
        return if RecordingStudioStripe.configuration.local_mode?

        redirect_to admin_screen_url("prices"),
                    alert: Copy.t("admin.alerts.prices_live_in_stripe",
                                  default: "Add prices in Stripe, then sync the product.")
      end

      def price_metadata
        metadata = {}
        metadata["meter"] = params[:meter] if params.key?(:meter)
        metadata["allowance"] = params[:allowance] if params.key?(:allowance)
        metadata["expiry_days"] = params[:expiry_days] if params.key?(:expiry_days)
        metadata
      end
    end
  end
end
