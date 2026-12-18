# frozen_string_literal: true

module RecordingStudioStripe
  class SyncProduct
    def self.call(product:)
      new(product: product).call
    end

    def initialize(product:)
      @product = product
    end

    def call
      raise ComplimentaryPlan, Copy.t("alerts.complimentary_no_stripe") if @product&.complimentary?

      stripe_product = StripeCatalog.retrieve_product(@product.stripe_id)
      UpsertProduct.call(stripe_product)
      StripeCatalog.import_prices(@product)
      @product.reload
    end
  end
end
