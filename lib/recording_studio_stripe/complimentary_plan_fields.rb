# frozen_string_literal: true

module RecordingStudioStripe
  module ComplimentaryPlanFields
    module_function

    def included_metadata(included, resets = {})
      data = {}
      reset_hash = resets.to_h.stringify_keys
      included.to_h.each do |name, value|
        key = name.to_s
        next unless meter_names.include?(key)
        next if value.blank?

        number = Integer(value)
        next unless number.positive?

        data["included_#{key}"] = number.to_s
        period = reset_hash[key].to_s
        data["reset_#{key}"] = ResetWindow::PERIODS.include?(period) ? period : "month"
      end
      data
    rescue ArgumentError, TypeError
      raise InvalidPrice, Copy.t("alerts.complimentary_included_number")
    end

    def meter_names
      configured = RecordingStudioStripe.configuration.meters.to_h.keys.map(&:to_s)
      stored = Meter.pluck(:name)
      (configured | stored).uniq
    end
  end
end
