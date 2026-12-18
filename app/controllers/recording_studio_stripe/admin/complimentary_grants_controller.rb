# frozen_string_literal: true

module RecordingStudioStripe
  module Admin
    class ComplimentaryGrantsController < BaseController
      before_action :require_catalogue_admin!

      def new
        load_form
      end

      def create
        product = Product.find(params.require(:product_id))
        root = RecordingStudio::Recording.find(params.require(:root_recording_id))
        GrantComplimentaryPlan.call(
          root_recording: root,
          product: product,
          note: params[:note],
          actor: current_admin_actor
        )
        redirect_to admin_screen_url("subscriptions"),
                    notice: Copy.t("admin.notices.complimentary_granted", name: product.name)
      rescue ComplimentaryPlan, ActiveRecord::RecordNotFound, ActiveRecord::RecordInvalid => e
        flash.now[:alert] = e.message
        load_form
        render :new, status: :unprocessable_entity
      end

      private

      def load_form
        @plans = Product.where(complimentary: true, kind: "plan", active: true).order(:name)
        @workspaces = workspace_choices
      end

      def workspace_choices
        recordings = RecordingStudio::Recording.where(recordable_type: "Workspace").order(:created_at)
        names = Workspace.where(id: recordings.map(&:recordable_id)).pluck(:id, :name).to_h
        recordings.map do |recording|
          name = names[recording.recordable_id].presence || Copy.t("admin.complimentary.workspace_fallback")
          ["#{name} (#{recording.id})", recording.id]
        end
      end
    end
  end
end
