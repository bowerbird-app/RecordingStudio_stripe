# frozen_string_literal: true

require "test_helper"
require "devise/test/integration_helpers"

class RootSwitchDropdownTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  test "sign in page uses the devise layout and is not squished by the default layout" do
    get new_user_session_path

    assert_response :success
    assert_includes response.body, "admin@admin.com"
    assert_includes response.body, "Password"
    assert_includes response.body, 'data-theme="rounded"'
    refute_includes response.body, "data-recording-studio-default-layout"
    refute_includes response.body, "mt-28"
    refute_includes response.body, "fixed inset-0"
  end

  test "home page renders the root switch dropdown trigger" do
    user = User.find_or_create_by!(email: "root-switch-test@example.com") do |record|
      record.password = "Password123!"
      record.password_confirmation = "Password123!"
    end

    sign_in user
    Current.actor = user

    workspace = Workspace.create!(name: "Dropdown Workspace")
    recording = RecordingStudio.create_root_recording!(workspace, actor: root_actor)
    grant_owner_access!(recording: recording, actor: user)

    get root_path

    assert_response :success
    assert_includes response.body, workspace.name
    assert_select "body[data-dummy-sidebar-layout='true']", count: 1
    assert_select "[data-controller='flat-pack--sidebar-layout']", count: 1
    refute_includes response.body, "data-recording-studio-default-layout"
    assert_select "body[data-theme='rounded']", count: 1
    assert_select "html[data-theme='rounded']", count: 1
    assert_select "nav[aria-label='Workspace'] a[href='/']"
    assert_select "nav[aria-label='Workspace'] a[href='/plans']"
    assert_select "nav[aria-label='Workspace'] a[href='/billing']"
    assert_select "nav[aria-label='Workspace'] a[href='/billing/usage']"
    assert_select "nav[aria-label='Workspace'] a[href='/pricing']"
    refute_select "a[aria-label='Close']"
  end

  test "root switch page renders with the host default layout" do
    user = User.find_or_create_by!(email: "root-switch-page-test@example.com") do |record|
      record.password = "Password123!"
      record.password_confirmation = "Password123!"
    end

    sign_in user
    Current.actor = user

    workspace = Workspace.create!(name: "Switch Page Workspace")
    recording = RecordingStudio.create_root_recording!(workspace, actor: root_actor)
    grant_owner_access!(recording: recording, actor: user)

    get "/recording_studio_root_switchable/v1/root_switch?scope=all_workspaces"

    assert_response :success
    assert_select "body[data-recording-studio-default-layout='true']", count: 1
    refute_includes response.body, "flat-pack-sidebar-layout"
  end

  test "switching returns to the current page when it is a valid internal route" do
    user = User.find_or_create_by!(email: "root-switch-redirect-test@example.com") do |record|
      record.password = "Password123!"
      record.password_confirmation = "Password123!"
    end

    sign_in user
    Current.actor = user

    source_workspace = Workspace.create!(name: "Source Workspace")
    target_workspace = Workspace.create!(name: "Target Workspace")
    target_root_recording = RecordingStudio.create_root_recording!(target_workspace, actor: root_actor)
    source_root_recording = RecordingStudio.create_root_recording!(source_workspace, actor: root_actor)
    grant_owner_access!(recording: source_root_recording, actor: user)
    grant_owner_access!(recording: target_root_recording, actor: user)

    patch "/recording_studio_root_switchable/v1/root_switch", params: {
      scope: "all_workspaces",
      root_switch: {
        root_recording_id: target_root_recording.id,
        return_to: "/docs/install"
      }
    }

    assert_redirected_to "/docs/install"
  end

  test "switching falls back to home when return_to is not a valid internal route" do
    user = User.find_or_create_by!(email: "root-switch-fallback-test@example.com") do |record|
      record.password = "Password123!"
      record.password_confirmation = "Password123!"
    end

    sign_in user
    Current.actor = user

    source_workspace = Workspace.create!(name: "Fallback Source Workspace")
    target_workspace = Workspace.create!(name: "Fallback Target Workspace")
    target_root_recording = RecordingStudio.create_root_recording!(target_workspace, actor: root_actor)
    source_root_recording = RecordingStudio.create_root_recording!(source_workspace, actor: root_actor)
    grant_owner_access!(recording: source_root_recording, actor: user)
    grant_owner_access!(recording: target_root_recording, actor: user)

    patch "/recording_studio_root_switchable/v1/root_switch", params: {
      scope: "all_workspaces",
      root_switch: {
        root_recording_id: target_root_recording.id,
        return_to: "/not-a-real-route"
      }
    }

    assert_redirected_to "/"
  end

  test "studio admin is in the root switcher and opens /admin after switch" do
    user = User.find_or_create_by!(email: "admin@admin.com") do |record|
      record.password = "Password"
      record.password_confirmation = "Password"
    end
    sign_in user
    Current.actor = user

    workspace = Workspace.find_or_create_by!(name: "Studio Workspace")
    workspace_recording = RecordingStudio.create_root_recording!(workspace, actor: root_actor)
    admin_root = AdminRoot.find_or_create_by!(name: "Studio Admin")
    admin_recording = RecordingStudio.create_root_recording!(admin_root, actor: root_actor)
    grant_owner_access!(recording: workspace_recording, actor: user)
    grant_owner_access!(recording: admin_recording, actor: user)

    scope = RecordingStudioRootSwitchable.configuration.scopes.fetch("all_workspaces")
    root_ids = scope.available_roots.call(actor: user).map(&:id)
    assert_includes root_ids, admin_recording.id

    patch "/recording_studio_root_switchable/v1/root_switch", params: {
      scope: "all_workspaces",
      root_switch: {
        root_recording_id: admin_recording.id,
        return_to: "/admin"
      }
    }

    follow_redirect!
    assert_response :success
    get "/admin/sections/stripe"
    assert_response :success
    assert_includes response.body, "Stripe"
    assert_includes response.body, "Products"
  end
end
