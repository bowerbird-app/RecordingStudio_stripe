# frozen_string_literal: true

module RecordingStudioStripe
  module Admin
    class LimitParams
      def self.call(limits, units: {})
        new(limits, units).call
      end

      def initialize(limits, units)
        @limits = limits.to_h.stringify_keys
        @units = units.to_h.stringify_keys
      end

      def call
        @limits.each_with_object({}) do |(name, value), converted|
          converted[name] = quantity(name, value)
        end
      end

      private

      def quantity(name, value)
        return value unless Limits.known?(name)
        return value unless Limits.fetch(name).bytes?

        unit = @units[name]
        return value unless Limits::ByteUnits.known?(unit)

        Limits::ByteUnits.to_bytes(value, unit)
      end
    end
  end
end
