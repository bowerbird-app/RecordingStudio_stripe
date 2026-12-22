# frozen_string_literal: true

module RecordingStudioStripe
  module ProductMeterAllowances
    extend ActiveSupport::Concern

    class_methods do
      def drop_meter_keys!(name)
        included_key = "included_#{name}"
        reset_key = "reset_#{name}"
        find_each do |product|
          data = (product.metadata || {}).stringify_keys
          changed = data.key?(included_key) || data.key?(reset_key)
          data.delete(included_key)
          data.delete(reset_key)
          product.update!(metadata: data) if changed
        end
      end
    end

    def included_quantity(meter_name)
      (metadata || {})["included_#{meter_name}"].to_i
    end

    def reset_period(meter_name)
      raw = (metadata || {})["reset_#{meter_name}"].to_s
      return raw if ResetWindow::PERIODS.include?(raw)

      "month"
    end

    def assign_meter_allowances(included, resets = nil)
      return if allowance?
      return if included.nil? && resets.nil?

      self.metadata = merge_meter_metadata(included, resets)
    end

    def meter_metadata
      meter_names.each_with_object({}) do |name, data|
        quantity = included_quantity(name)
        next unless quantity.positive?

        data["included_#{name}"] = quantity.to_s
        data["reset_#{name}"] = reset_period(name)
      end
    end

    private

    def merge_meter_metadata(included, resets)
      data = (metadata || {}).stringify_keys
      included_hash = included.to_h.stringify_keys
      reset_hash = resets.to_h.stringify_keys
      meter_names.each do |name|
        apply_meter_metadata(data, name, included_hash[name], reset_hash[name])
      end
      data
    end

    def apply_meter_metadata(data, name, included_value, reset_value)
      included_key = "included_#{name}"
      reset_key = "reset_#{name}"
      if included_value.blank? || included_value.to_i <= 0
        data.delete(included_key)
        data.delete(reset_key)
        return
      end

      data[included_key] = included_value.to_i.to_s
      period = reset_value.to_s
      data[reset_key] = ResetWindow::PERIODS.include?(period) ? period : "month"
    end

    def meter_names
      configured = RecordingStudioStripe.configuration.meters.to_h.keys.map(&:to_s)
      stored = (metadata || {}).stringify_keys.keys.filter_map do |key|
        key.delete_prefix("included_") if key.start_with?("included_")
      end
      (configured | stored | Meter.pluck(:name)).uniq
    end
  end
end
