# frozen_string_literal: true

module RecordingStudioStripe
  # Cancels a live complimentary subscription before a paid one in the same
  # plan group is saved, so the one-live-subscription index does not collide.
  class ComplimentaryRetirement
    def self.call(root_recording:, subscription_type:, status:, keeping: nil)
      new(
        root_recording: root_recording,
        subscription_type: subscription_type,
        status: status,
        keeping: keeping
      ).call
    end

    def initialize(root_recording:, subscription_type:, status:, keeping:)
      @root_recording = root_recording
      @subscription_type = subscription_type
      @status = status
      @keeping = keeping
    end

    def call
      return unless RecordingStudioStripe::Subscription::ACTIVE_STATUSES.include?(@status.to_s)

      scope = RecordingStudioStripe::Subscription.where(
        root_recording_id: @root_recording.id,
        subscription_type: @subscription_type,
        complimentary: true,
        status: RecordingStudioStripe::Subscription::ACTIVE_STATUSES
      )
      scope = scope.where.not(id: @keeping.id) if @keeping&.persisted?
      scope.find_each { |row| row.update!(status: "canceled", cancel_at_period_end: false) }
    end
  end
end
