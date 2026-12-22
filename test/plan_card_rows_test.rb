# frozen_string_literal: true

require "test_helper"

class PlanCardRowsTest < Minitest::Test
  ProductStub = Struct.new(:subscription_type, :limits, :paywalls, :card, :metadata, keyword_init: true) do
    def limit_quantity(name)
      limits.to_h.stringify_keys[name.to_s].to_i
    end

    def included_quantity(name)
      metadata.to_h.stringify_keys["included_#{name}"].to_i
    end

    def plan_card_settings
      (card || {}).stringify_keys
    end
  end

  PaywallStub = Struct.new(:name, :label, keyword_init: true)

  def setup
    configuration = RecordingStudioStripe.configuration
    @previous = %i[limits meters paywalls subscription_types].index_with { |name| configuration.public_send(name) }
    configuration.subscription_types = { "studio" => { "label" => "Studio" } }
    configuration.limits = {
      "press_kits" => {
        "label" => "Press kits",
        "recordable_type" => "PressKit",
        "subscription_type" => "studio",
        "plan_line" => "%<quantity>s press kits"
      }
    }
    configuration.meters = {
      "ai_tokens" => { "label" => "AI tokens" },
      "api_calls" => { "label" => "API calls" }
    }
    configuration.paywalls = {
      "generate_image" => { "label" => "Generate an image" },
      "export_csv" => { "label" => "Export a CSV" }
    }
  end

  def teardown
    @previous.each { |name, value| RecordingStudioStripe.configuration.public_send("#{name}=", value) }
  end

  def test_rows_follow_the_card_and_use_its_text
    rows = rows_for(product)

    assert_equal %w[limit:press_kits meter:ai_tokens meter:api_calls paywall:generate_image paywall:export_csv],
                 rows.map(&:key)
    assert_equal ["3 press kits", "1m ai tokens", "10k api calls", "Generate an image", "Export a CSV"],
                 rows.map(&:text)
    assert_equal ["Press kits", "AI tokens", "API calls", "Generate an image", "Export a CSV"],
                 rows.map(&:source)
  end

  def test_saved_order_ranks_first_and_the_rest_keep_card_order
    rows = rows_for(product(card: { "order" => %w[paywall:generate_image meter:api_calls gone:line] }))

    assert_equal %w[paywall:generate_image meter:api_calls limit:press_kits meter:ai_tokens paywall:export_csv],
                 rows.map(&:key)
  end

  def test_hidden_lines_stay_in_the_list
    rows = rows_for(product(card: { "hide" => ["meter:api_calls"] })).index_by(&:key)

    assert rows.fetch("meter:api_calls").hidden
    assert_equal "10k api calls", rows.fetch("meter:api_calls").text
    refute rows.fetch("meter:ai_tokens").hidden
  end

  def test_custom_text_rides_along_without_replacing_the_auto_text
    card = { "labels" => { "limit:press_kits" => "Room for three press kits" } }
    rows = rows_for(product(card: card)).index_by(&:key)

    assert_equal "Room for three press kits", rows.fetch("limit:press_kits").label
    assert_equal "3 press kits", rows.fetch("limit:press_kits").text
    assert_equal "Press kits", rows.fetch("limit:press_kits").source
    assert_nil rows.fetch("meter:ai_tokens").label
  end

  def test_saved_extra_lines_join_the_list
    extra = { "key" => "priority", "text" => "Someone picks up the phone", "icon" => "phone" }
    rows = rows_for(product(card: { "extras" => [extra], "order" => %w[extra:priority] }))

    assert_equal "extra:priority", rows.first.key
    assert_equal "Someone picks up the phone", rows.first.text
    assert_equal "Custom line", rows.first.source
    assert_predicate rows.first, :extra?
    refute_predicate rows.second, :extra?
  end

  def test_several_custom_lines_are_numbered
    extras = [
      { "key" => "priority", "text" => "Someone picks up the phone" },
      { "key" => "studio", "text" => "A room is held for you" }
    ]
    rows = rows_for(product(card: { "extras" => extras })).select(&:extra?)

    assert_equal ["Custom line 1", "Custom line 2"], rows.map(&:source)
  end

  def test_a_new_plan_lists_every_line_by_name
    rows = RecordingStudioStripe::PlanCardRows.for(product: nil, subscription_type: "studio")

    assert_equal ["Press kits", "AI tokens", "API calls", "Generate an image", "Export a CSV"], rows.map(&:text)
    assert_equal rows.map(&:text), rows.map(&:source)
    assert(rows.none?(&:hidden))
    assert(rows.all? { |row| row.label.nil? })
  end

  private

  def rows_for(plan)
    RecordingStudioStripe::PlanCardRows.for(product: plan, subscription_type: "studio")
  end

  def product(card: {})
    ProductStub.new(
      subscription_type: "studio",
      limits: { "press_kits" => 3 },
      paywalls: [PaywallStub.new(name: "generate_image", label: "Generate an image")],
      card: card,
      metadata: { "included_ai_tokens" => "1000000", "included_api_calls" => "10000" }
    )
  end
end
