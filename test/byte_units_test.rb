# frozen_string_literal: true

require "test_helper"

class ByteUnitsTest < Minitest::Test
  Units = RecordingStudioStripe::Limits::ByteUnits

  def test_split_picks_the_largest_unit_that_divides_evenly
    assert_equal %w[2 GB], Units.split(2 * 1024 * 1024 * 1024)
    assert_equal %w[50 MB], Units.split(50 * 1024 * 1024)
    assert_equal %w[3 KB], Units.split(3 * 1024)
    assert_equal %w[1500 B], Units.split(1500)
    assert_equal %w[1024 GB], Units.split(1024 * 1024 * 1024 * 1024)
  end

  def test_split_falls_back_to_bytes_when_nothing_larger_divides
    assert_equal %w[1536 B], Units.split(1536)
  end

  def test_blank_and_zero_default_to_megabytes
    assert_equal ["", "MB"], Units.split(nil)
    assert_equal ["", "MB"], Units.split(String.new)
    assert_equal ["", "MB"], Units.split(0)
  end

  def test_to_bytes_multiplies_by_the_binary_unit
    assert_equal "50", Units.to_bytes("50", "B")
    assert_equal (3 * 1024).to_s, Units.to_bytes("3", "KB")
    assert_equal (50 * 1024 * 1024).to_s, Units.to_bytes("50", "mb")
    assert_equal (2 * 1024 * 1024 * 1024).to_s, Units.to_bytes("2", "GB")
    assert_equal "", Units.to_bytes("", "MB")
  end

  def test_known_units
    assert Units.known?("B")
    assert Units.known?(" kb ")
    refute Units.known?("TB")
    refute Units.known?("")
  end

  def test_limit_params_convert_picker_values_and_keep_raw_integers
    previous = RecordingStudioStripe.configuration.limits
    RecordingStudioStripe.configuration.limits = {
      "max_file_bytes" => { "aggregation" => "per_item", "unit" => "bytes" },
      "press_kits" => { "label" => "Press kits", "recordable_type" => "PressKit" }
    }

    converted = RecordingStudioStripe::Admin::LimitParams.call(
      { "max_file_bytes" => "50", "press_kits" => "4" },
      units: { "max_file_bytes" => "MB" }
    )
    raw = RecordingStudioStripe::Admin::LimitParams.call(
      { "max_file_bytes" => (2 * 1024 * 1024 * 1024).to_s, "press_kits" => "4" }
    )

    assert_equal (50 * 1024 * 1024).to_s, converted.fetch("max_file_bytes")
    assert_equal "4", converted.fetch("press_kits")
    assert_equal (2 * 1024 * 1024 * 1024).to_s, raw.fetch("max_file_bytes")
  ensure
    RecordingStudioStripe.configuration.limits = previous
  end
end
