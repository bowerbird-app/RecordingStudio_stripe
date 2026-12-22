# frozen_string_literal: true

module RecordingStudioStripe
  module Admin
    module ProductMeterParams
      private

      def product_included
        return {} unless params[:included]

        params.require(:included).permit(*meter_names).to_h
      end

      def product_resets
        return {} unless params[:reset]

        params.require(:reset).permit(*meter_names).to_h
      end

      def meter_names
        RecordingStudioStripe::Meter.order(:name).pluck(:name)
      end
    end
  end
end
