# frozen_string_literal: true

module RecordingStudioStripe
  class GrantComplimentaryPlan
    def self.call(root_recording:, product:, note: nil, actor: nil)
      new(root_recording: root_recording, product: product, note: note, actor: actor).call
    end

    def initialize(root_recording:, product:, note:, actor:)
      @root_recording = root_recording
      @product = product
      @note = note
      @actor = actor
    end

    def call
      validate!
      type = @product.subscription_type
      ApplicationRecord.transaction do
        AdvisoryLock.hold(ApplicationRecord.connection, "complimentary:#{@root_recording.id}:#{type}")
        refuse_paid!(type)
        replace_complimentary!(type)
        Subscription.create!(
          complimentary: true,
          stripe_id: nil,
          customer: nil,
          status: "active",
          price: @product.monthly_price,
          root_recording_id: @root_recording.id,
          subscription_type: type,
          metadata: grant_metadata
        )
      end
    end

    private

    def validate!
      raise ComplimentaryPlan, Copy.t("alerts.pick_workspace") if @root_recording.blank?
      return if @product&.complimentary? && @product.plan? && @product.active? && @product.monthly_price

      raise ComplimentaryPlan, Copy.t("alerts.complimentary_not_a_plan")
    end

    def refuse_paid!(type)
      return unless paid_live?(type)

      raise ComplimentaryPlan, Copy.t("alerts.complimentary_cancel_paid_first")
    end

    def paid_live?(type)
      Subscription.current.exists?(
        root_recording_id: @root_recording.id,
        subscription_type: type,
        complimentary: false
      )
    end

    def replace_complimentary!(type)
      Subscription.current.where(
        root_recording_id: @root_recording.id,
        subscription_type: type,
        complimentary: true
      ).find_each do |subscription|
        subscription.update!(status: "canceled", cancel_at_period_end: false)
      end
    end

    def grant_metadata
      data = {}
      note = @note.to_s.strip
      data["note"] = note if note.present?
      actor_id = @actor.respond_to?(:id) ? @actor.id : nil
      data["granted_by"] = actor_id.to_s if actor_id.present?
      data
    end
  end
end
