# frozen_string_literal: true

module RecordingStudioStripe
  module Admin
    class SubscriptionsController < BaseController
      before_action :require_catalogue_admin!

      def revoke
        subscription = Subscription.find(params[:id])
        RevokeComplimentaryPlan.call(subscription: subscription, actor: current_admin_actor)
        redirect_to admin_screen_url("subscriptions"), notice: Copy.t("admin.notices.complimentary_revoked")
      rescue ComplimentaryPlan, ActiveRecord::RecordNotFound => e
        redirect_to admin_screen_url("subscriptions"), alert: e.message
      end
    end
  end
end
