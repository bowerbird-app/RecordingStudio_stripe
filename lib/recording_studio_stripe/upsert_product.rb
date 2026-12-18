# frozen_string_literal: true

module RecordingStudioStripe
  class UpsertProduct
    def self.call(stripe_product)
      new(stripe_product).call
    end

    def initialize(stripe_product)
      @stripe_product = stripe_product
    end

    def call
      product = Product.find_by(stripe_id: @stripe_product.id)
      return unless product

      metadata = stringify(@stripe_product.try(:metadata))
      preserve_local_metadata(product, metadata)
      type = SubscriptionTypes.normalize(
        metadata["subscription_type"].presence || product.subscription_type
      )
      product.assign_attributes(
        name: @stripe_product.name,
        description: @stripe_product.try(:description),
        kind: metadata["kind"].presence_in(Product::KINDS) || product.kind || "plan",
        active: @stripe_product.try(:active) != false,
        subscription_type: type,
        metadata: metadata
      )
      product.save!
      product
    end

    private

    def preserve_local_metadata(product, metadata)
      card = product.plan_card_settings
      metadata["plan_card"] = card if card.present?

      local = stringify(product.metadata)
      %w[trial_days trial_unit_amount].each do |key|
        next if metadata.key?(key)

        metadata[key] = local[key] if local[key].present?
      end
    end

    def stringify(metadata)
      return {} if metadata.blank?

      metadata.to_h.stringify_keys
    end
  end
end
