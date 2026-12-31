# frozen_string_literal: true

ENV["RAILS_ENV"] = "test"
require_relative "test_helper"
require_relative "dummy/config/environment"

require "rails/test_help"

class RecordingStudioDeclarationsTest < ActiveSupport::TestCase
  setup do
    @user = User.find_or_create_by!(email: "declarations@example.com") do |user|
      user.password = "Password"
      user.password_confirmation = "Password"
    end
    Current.actor = @user
  end

  teardown do
    Current.actor = nil
  end

  test "dummy recordable declarations validate and expose parent/root introspection" do
    assert RecordingStudio.validate_recordable_declarations!
    assert_equal %w[AdminRoot Workspace].sort, RecordingStudio.root_recordable_types.sort
    assert_equal %w[Workspace Folder], RecordingStudio.allowed_parent_types_for("Folder")
    assert_equal %w[Workspace Folder], RecordingStudio.allowed_parent_types_for(Page)
    assert_equal %w[Workspace Folder], RecordingStudio.allowed_parent_types_for("PressKit")
    assert_equal %w[AdminRoot], RecordingStudio.allowed_parent_types_for("AdminHomeWidget")
  end

  test "root recordable creates a root recording" do
    workspace = Workspace.create!(name: unique_name("Root Workspace"))

    assert_nil RecordingStudio.root_recording_for(workspace)

    root_recording = RecordingStudio.create_root_recording!(workspace, actor: @user)

    assert_predicate root_recording, :persisted?
    assert_equal workspace, root_recording.recordable
    assert_nil root_recording.parent_recording_id
    assert_equal root_recording.id, root_recording.root_recording_id
    assert_equal 1, root_recording.events.where(action: "created").count

    again = RecordingStudio.create_root_recording!(workspace, actor: @user)

    assert_equal root_recording, again
    assert_equal 1, root_recording.events.where(action: "created").count
    assert_equal root_recording, RecordingStudio.root_recording_for(workspace)
  end

  test "allowed child can be recorded under a workspace root" do
    workspace = Workspace.create!(name: unique_name("Child Workspace"))
    root_recording = RecordingStudio.create_root_recording!(workspace, actor: @user)
    grant_admin_access!(root_recording)
    folder = Folder.new(name: unique_name("Allowed Folder"))

    event = RecordingStudio.record!(
      action: "created",
      recordable: folder,
      root_recording: root_recording,
      parent_recording: root_recording,
      actor: @user
    )

    assert_equal folder, event.recording.recordable
    assert_equal root_recording, event.recording.parent_recording
  end

  test "page can be recorded under allowed workspace and folder parents" do
    workspace = Workspace.create!(name: unique_name("Page Workspace"))
    root_recording = RecordingStudio.create_root_recording!(workspace, actor: @user)
    folder_recording = record_child(Folder.new(name: unique_name("Page Folder")), root_recording, root_recording)

    workspace_page_recording = record_child(
      Page.new(title: unique_name("Workspace Page")),
      root_recording,
      root_recording
    )
    folder_page_recording = record_child(Page.new(title: unique_name("Folder Page")), root_recording, folder_recording)

    assert_equal root_recording, workspace_page_recording.parent_recording
    assert_equal folder_recording, folder_page_recording.parent_recording
  end

  test "child recordable cannot be created as a root" do
    folder = Folder.create!(name: unique_name("Root Rejected Folder"))

    assert_raises(RecordingStudio::RootNotAllowed) do
      RecordingStudio.create_root_recording!(folder, actor: @user)
    end

    assert_raises(RecordingStudio::RootNotAllowed) do
      RecordingStudio.root_recording_for(folder)
    end
  end

  test "parentless child under an existing root is invalid" do
    workspace = Workspace.create!(name: unique_name("Parentless Workspace"))
    root_recording = RecordingStudio.create_root_recording!(workspace, actor: @user)
    folder = Folder.create!(name: unique_name("Parentless Folder"))
    recording = RecordingStudio::Recording.new(root_recording: root_recording, recordable: folder)

    assert_not recording.valid?
    assert_includes recording.errors[:parent_recording_id].join, "cannot be blank"
  end

  test "page cannot be recorded under another page" do
    workspace = Workspace.create!(name: unique_name("Invalid Page Workspace"))
    root_recording = RecordingStudio.create_root_recording!(workspace, actor: @user)
    page_recording = record_child(Page.new(title: unique_name("Parent Page")), root_recording, root_recording)

    error = assert_raises(RecordingStudio::InvalidParent) do
      record_child(Page.new(title: unique_name("Nested Page")), root_recording, page_recording)
    end
    assert_equal "Page cannot be recorded under Page", error.message
  end

  test "accessible and stripe are enabled on workspace, not on folder or page" do
    assert RecordingStudio.capability_enabled?(:accessible, for: "Workspace")
    assert RecordingStudio.capability_enabled?(:stripe, for: "Workspace")
    refute RecordingStudio.capability_enabled?(:accessible, for: "Folder")
    refute RecordingStudio.capability_enabled?(:accessible, for: "Page")
    refute RecordingStudio.capability_enabled?(:stripe, for: "Folder")
    refute RecordingStudio.capability_enabled?(:stripe, for: "Page")
    refute RecordingStudio.capability_enabled?(:stripe, for: "PressKit")
    refute RecordingStudio.capability_enabled?(:accessible, for: "PressKit")
  end

  private

  def record_child(recordable, root_recording, parent_recording)
    grant_admin_access!(root_recording)
    RecordingStudio.record!(
      action: "created",
      recordable: recordable,
      root_recording: root_recording,
      parent_recording: parent_recording,
      actor: @user
    ).recording
  end

  def grant_admin_access!(recording)
    return if RecordingStudioAccessible.authorized?(actor: @user, recording: recording, role: :admin)

    result = RecordingStudioAccessible.bootstrap_owner_access!(
      recording: recording,
      actor: @user
    )
    raise(result.error || "Failed to bootstrap admin access") if result.failure?
  end

  def unique_name(prefix)
    "#{prefix} #{SecureRandom.hex(4)}"
  end
end
