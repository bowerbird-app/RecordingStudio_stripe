# frozen_string_literal: true

module RecordingStudioStripe
  class Limits
    module ByteUnits
      NAMES = %w[B KB MB GB].freeze
      FACTORS = {
        "B" => 1,
        "KB" => 1024,
        "MB" => 1024**2,
        "GB" => 1024**3
      }.freeze
      DEFAULT = "MB"

      module_function

      def known?(unit)
        FACTORS.key?(normalize(unit))
      end

      def normalize(unit)
        unit.to_s.strip.upcase
      end

      def split(amount)
        bytes = integer(amount)
        return ["", DEFAULT] unless bytes&.positive?

        NAMES.reverse_each do |name|
          factor = FACTORS.fetch(name)
          next if factor == 1
          next unless (bytes % factor).zero?

          return [(bytes / factor).to_s, name]
        end

        [bytes.to_s, "B"]
      end

      def to_bytes(value, unit)
        return "" if value.blank?

        number = integer(value) || value.to_s.to_i
        (number * FACTORS.fetch(normalize(unit))).to_s
      end

      def integer(value)
        return if value.blank?

        Integer(value.to_s.strip, exception: false)
      end
    end
  end
end
