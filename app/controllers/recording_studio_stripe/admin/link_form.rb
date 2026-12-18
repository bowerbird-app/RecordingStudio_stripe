# frozen_string_literal: true

module RecordingStudioStripe
  module Admin
    module LinkForm
      private

      def assign_link_choice
        @stripe_choice = StripeCatalog.link_choice(params[:stripe_id])
        return if @stripe_choice

        redirect_to new_admin_product_path, alert: link_choice_alert
      rescue Stripe::StripeError => e
        redirect_to new_admin_product_path, alert: e.message
      end

      def remember_link_choice
        @stripe_choice = StripeCatalog.link_choice(params[:stripe_id], unlinked: false)
      rescue Stripe::StripeError
        @stripe_choice = nil
      ensure
        load_stripe_products if @stripe_choice.nil?
      end

      def link_choice_alert
        if Product.exists?(stripe_id: params[:stripe_id].to_s)
          Copy.t("admin.alerts.already_linked", default: "That Stripe product is already linked.")
        else
          Copy.t("admin.alerts.stripe_product_missing", default: "That Stripe product was not found.")
        end
      end
    end
  end
end
