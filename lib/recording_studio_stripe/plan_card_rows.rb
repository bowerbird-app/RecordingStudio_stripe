# frozen_string_literal: true

module RecordingStudioStripe
  # Every line Admin can sort, hide, or reword on a plan card, in card order.
  # Hidden lines stay in the list so staff can show them again.
  class PlanCardRows
    Row = Data.define(:key, :text, :label, :hidden, :source) do
      # Extra lines are reworded in their own editor, so their row has no text field.
      def extra?
        key.start_with?("extra:")
      end
    end

    def self.for(product:, subscription_type:)
      new(product, subscription_type).rows
    end

    def initialize(product, subscription_type)
      @product = product
      @subscription_type = subscription_type
      @settings = PlanCardSettings.normalize(product&.plan_card_settings)
    end

    def rows
      labels = @settings.fetch("labels", {})
      sources = source_names
      ranked_keys.map do |key|
        Row.new(
          key: key,
          text: texts.fetch(key),
          label: labels[key],
          hidden: @settings["hide"].include?(key),
          source: sources.fetch(key, texts.fetch(key))
        )
      end
    end

    private

    def ranked_keys
      ranking = @settings["order"] & texts.keys
      ranking + (texts.keys - ranking)
    end

    def texts
      @texts ||= card_texts.merge(option_texts) { |_key, card_text, _option_label| card_text }
    end

    def card_texts
      return {} if @product.nil?

      PlanFeatureCandidates.new(@product, nil, @settings).lines.to_h { |line| [line.key, line.text] }
    end

    def option_texts
      PlanFeatures.hide_options(subscription_type: @subscription_type).to_h
    end

    def source_names
      extras = ranked_keys.select { |key| key.start_with?("extra:") }
      option_texts.merge(custom_line_sources(extras))
    end

    def custom_line_sources(keys)
      keys.each_with_index.to_h do |key, index|
        [key, custom_line_name(index, keys.size)]
      end
    end

    def custom_line_name(index, count)
      return Copy.t("admin.plan_card.custom_line") if count == 1

      Copy.t("admin.plan_card.custom_line_numbered", number: index + 1)
    end
  end
end
