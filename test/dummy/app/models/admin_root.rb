# frozen_string_literal: true

class AdminRoot < ApplicationRecord
  include RecordingStudio::Recordable
  include RecordingStudioStripe::AdminSupport
  include RecordingStudio::Capabilities::Orderable.to(allows: [ "AdminHomeWidget" ])

  recording_studio_recordable label: "Admin", root: true, shared: false
  RecordingStudio.enable_capability(:accessible, on: self)

  validates :name, presence: true
end
