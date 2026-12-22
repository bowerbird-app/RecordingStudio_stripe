# frozen_string_literal: true

module RecordingStudioStripe
  module Admin
    class ComplimentaryPlansController < BaseController
      before_action :require_catalogue_admin!

      def new
        @kind = "plan"
        @selected_paywall_names = Array(params[:paywall_names])
      end

      def create
        product = CreateComplimentaryPlan.call(**plan_attrs)
        redirect_to admin_screen_url("products"), notice: saved_notice("admin.notices.complimentary_created", product)
      rescue InvalidPrice, ComplimentaryPlan, ActiveRecord::RecordInvalid => e
        flash.now[:alert] = e.message
        @kind = "plan"
        @selected_paywall_names = Array(params[:paywall_names])
        render :new, status: :unprocessable_entity
      end

      def edit
        @product = Product.find(params[:id])
        raise ComplimentaryPlan, Copy.t("alerts.complimentary_not_a_plan") unless @product.complimentary?

        @kind = "plan"
        @price = @product.monthly_price
        @selected_paywall_names = @product.paywalls.map(&:name)
      rescue ComplimentaryPlan => e
        redirect_to admin_screen_url("products"), alert: e.message
      end

      def update
        @product = Product.find(params[:id])
        UpdateComplimentaryPlan.call(product: @product, **plan_attrs)
        redirect_to admin_screen_url("products"), notice: saved_notice("admin.notices.complimentary_saved", @product)
      rescue InvalidPrice, ComplimentaryPlan, ActiveRecord::RecordInvalid => e
        flash.now[:alert] = e.message
        @kind = "plan"
        @price = @product&.monthly_price
        @selected_paywall_names = Array(params[:paywall_names])
        render :edit, status: :unprocessable_entity
      end

      private

      def plan_attrs
        {
          name: params.require(:name),
          description: params[:description],
          subscription_type: params[:subscription_type],
          paywall_names: Array(params[:paywall_names]),
          limits: plan_limits,
          included: included_meters,
          resets: reset_meters
        }
      end

      def plan_limits
        return {} unless Limits.configured?
        return {} unless params[:limits]

        LimitParams.call(params.require(:limits).permit(*Limits.keys), units: limit_unit_params)
      end

      def limit_unit_params
        return {} unless params[:limit_units]

        params.require(:limit_units).permit(*Limits.keys).to_h
      end

      def included_meters
        return {} unless params[:included]

        params.require(:included).permit(*ComplimentaryPlanFields.meter_names).to_h
      end

      def reset_meters
        return {} unless params[:reset]

        params.require(:reset).permit(*ComplimentaryPlanFields.meter_names).to_h
      end

      def saved_notice(key, product)
        Copy.t(key, name: product.name)
      end
    end
  end
end
