# frozen_string_literal: true

module RecordingStudioStripe
  module Admin
    module ProductPreview
      extend ActiveSupport::Concern

      def preview
        @product = Product.find(params[:id])
        unless @product.plan? && !@product.complimentary?
          head :not_found
          return
        end

        @preview_product = PlanCardPreview.call(product: @product, **preview_attrs)
        @interval = PlanIntervals.choose([@preview_product], "month")
        render :preview, layout: false
      end

      private

      def catalogue_access_role
        return :view if action_name == "preview"

        super
      end

      def preview_attrs
        {
          name: params[:name],
          paywall_names: Array(params[:paywall_names]),
          subscription_type: params[:subscription_type],
          limits: params[:limits] ? product_limits : nil,
          included: params[:included] ? product_included : nil,
          resets: params[:reset] ? product_resets : nil,
          plan_card: product_plan_card,
          trial_days: params[:trial_days],
          trial_unit_amount: params[:trial_unit_amount]
        }
      end
    end
  end
end
