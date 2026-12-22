# frozen_string_literal: true

require "test_helper"

class PlanCardHelperTest < ActionView::TestCase
  include RecordingStudioStripe::ApplicationHelper

  SavedCard = Struct.new(:plan_card_settings)

  test "pricing card disclosure opens for saved card changes" do
    assert stripe_plan_card_open?(SavedCard.new({ "labels" => { "limit:press_kits" => "Three press kits" } }))
    assert stripe_plan_card_open?(SavedCard.new({ "hide" => [ "meter:api_calls" ] }))
    assert stripe_plan_card_open?(SavedCard.new({ "order" => [ "meter:ai_tokens" ] }))
    assert stripe_plan_card_open?(SavedCard.new({ "extras" => [ { "key" => "phone", "text" => "Phone help" } ] }))
  end

  test "pricing card disclosure stays closed with nothing saved" do
    refute stripe_plan_card_open?(nil)
    refute stripe_plan_card_open?(SavedCard.new({}))
    refute stripe_plan_card_open?(SavedCard.new({ "hide" => [], "order" => [], "extras" => [], "subtitle" => "Hi" }))
  end
end
