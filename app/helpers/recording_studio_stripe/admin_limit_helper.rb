# frozen_string_literal: true

module RecordingStudioStripe
  module AdminLimitHelper
    def limit_input_label(definition)
      return definition.label if definition.unit.blank? || definition.bytes?

      t(
        "recording_studio.stripe.admin.limits.label_with_unit",
        label: definition.label,
        unit: definition.unit
      )
    end

    def byte_limit_parts(name)
      submitted_value = params.dig(:limits, name)
      submitted_unit = params.dig(:limit_units, name)
      if !submitted_value.nil? && Limits::ByteUnits.known?(submitted_unit)
        return [submitted_value, Limits::ByteUnits.normalize(submitted_unit)]
      end

      Limits::ByteUnits.split(stored_byte_quantity(name, submitted_value))
    end

    def meter_included_label(meter, scope)
      label = meter.label.to_s.downcase
      key = meter.unit.present? ? "included_with_unit" : "included"
      t("recording_studio.stripe.admin.#{scope}.#{key}", label: label, unit: meter.unit)
    end

    def meter_reset_options
      [
        [t("recording_studio.stripe.admin.products.reset_week"), "week"],
        [t("recording_studio.stripe.admin.products.reset_month"), "month"],
        [t("recording_studio.stripe.admin.products.reset_year"), "year"]
      ]
    end

    private

    def stored_byte_quantity(name, submitted_value)
      return submitted_value unless submitted_value.nil?
      return unless defined?(@product) && @product

      quantity = @product.limit_quantity(name)
      quantity.positive? ? quantity : nil
    end
  end
end
