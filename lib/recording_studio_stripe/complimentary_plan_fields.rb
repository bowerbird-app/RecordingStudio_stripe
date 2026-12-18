# frozen_string_literal: true

module RecordingStudioStripe
  module ComplimentaryPlanFields
    module_function

    def included_metadata(included)
      data = {}
      included.to_h.each do |name, value|
        key = name.to_s
        next unless meter_names.include?(key)
        next if value.blank?

        number = Integer(value)
        next unless number.positive?

        data["included_#{key}"] = number.to_s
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
