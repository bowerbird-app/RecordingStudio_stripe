# frozen_string_literal: true

module RecordingStudioStripe
  class RevokeComplimentaryPlan
    def self.call(subscription:, actor: nil)
      new(subscription: subscription, actor: actor).call
    end

    def initialize(subscription:, actor:)
      @subscription = subscription
      @actor = actor
    end

    def call
      raise ComplimentaryPlan, Copy.t("alerts.complimentary_staff_revoke") unless @subscription&.complimentary?
      return @subscription unless @subscription.active?

      data = @subscription.metadata.to_h.stringify_keys
      actor_id = @actor.respond_to?(:id) ? @actor.id : nil
      data["revoked_by"] = actor_id.to_s if actor_id.present?
      @subscription.update!(status: "canceled", cancel_at_period_end: false, metadata: data)
      @subscription
    end
  end
end
