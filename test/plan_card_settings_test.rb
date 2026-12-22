# frozen_string_literal: true

require "test_helper"

class PlanCardSettingsTest < Minitest::Test
  def test_subtitle_is_kept_and_a_blank_one_is_dropped
    settings = RecordingStudioStripe::PlanCardSettings.normalize(
      "title" => "  Remote team  ",
      "subtitle" => "  For small teams  ",
      "hide" => []
    )

    assert_equal "Remote team", settings["title"]
    assert_equal "For small teams", settings["subtitle"]
    assert_equal [], settings["hide"]

    cleared = RecordingStudioStripe::PlanCardSettings.normalize("title" => "   ", "subtitle" => "   ")

    refute cleared.key?("title")
    refute cleared.key?("subtitle")
    assert_equal [], cleared["extras"]
  end

  def test_order_reads_a_list_or_one_key_per_line
    from_list = RecordingStudioStripe::PlanCardSettings.normalize(
      "order" => [" meter:ai_tokens ", "", "limit:press_kits"]
    )
    from_text = RecordingStudioStripe::PlanCardSettings.normalize(
      "order" => "meter:ai_tokens\r\n\nlimit:press_kits\n"
    )

    assert_equal %w[meter:ai_tokens limit:press_kits], from_list["order"]
    assert_equal %w[meter:ai_tokens limit:press_kits], from_text["order"]
  end

  def test_labels_keep_custom_text_and_drop_blank_rows
    settings = RecordingStudioStripe::PlanCardSettings.normalize(
      labels: {
        "limit:press_kits" => "  Three press kits  ",
        "meter:ai_tokens" => "   ",
        "paywall:generate_image" => ""
      }
    )

    assert_equal({ "limit:press_kits" => "Three press kits" }, settings["labels"])
  end

  def test_labels_are_left_out_when_every_row_is_blank
    blank = RecordingStudioStripe::PlanCardSettings.normalize("labels" => { "limit:press_kits" => "" })
    missing = RecordingStudioStripe::PlanCardSettings.normalize("hide" => ["meter:api_calls"])
    junk = RecordingStudioStripe::PlanCardSettings.normalize("labels" => "limit:press_kits")

    refute blank.key?("labels")
    refute missing.key?("labels")
    refute junk.key?("labels")
  end

  def test_a_stored_card_without_labels_keeps_its_shape
    stored = {
      "hide" => ["meter:api_calls"],
      "order" => %w[limit:press_kits meter:ai_tokens],
      "extras" => [{ "key" => "priority", "text" => "Someone picks up the phone", "icon" => "phone" }],
      "subtitle" => "For the usual week"
    }

    assert_equal stored, RecordingStudioStripe::PlanCardSettings.normalize(stored)
  end

  def test_normalizing_twice_changes_nothing
    once = RecordingStudioStripe::PlanCardSettings.normalize(
      "hide" => ["meter:api_calls"],
      "order" => "limit:press_kits\nmeter:ai_tokens",
      "labels" => { "limit:press_kits" => " Kits " },
      "extras" => { "0" => { "text" => "Phone help", "icon" => "phone" } },
      "title" => " Quiet start "
    )

    assert_equal once, RecordingStudioStripe::PlanCardSettings.normalize(once)
  end
end
