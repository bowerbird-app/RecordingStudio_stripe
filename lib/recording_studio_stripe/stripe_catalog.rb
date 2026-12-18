# frozen_string_literal: true

module RecordingStudioStripe
  class StripeCatalog
    include StripeRequest

    def self.unlinked_active_products
      new.unlinked_active_products
    end

    def self.retrieve_product(stripe_id)
      new.retrieve_product(stripe_id)
    end

    def self.import_prices(product)
      new.import_prices(product)
    end

    def unlinked_active_products
      linked = Product.pluck(:stripe_id)
      each_item(products_list).filter_map do |stripe_product|
        stripe_id = stripe_get(stripe_product, :id).to_s
        next if stripe_id.blank? || linked.include?(stripe_id)

        name = stripe_get(stripe_product, :name).to_s
        next if name.blank?

        summary = price_summary(stripe_id)
        label = summary.present? ? "#{name}, #{summary}" : name
        [label, stripe_id]
      end
    end

    def retrieve_product(stripe_id)
      stripe_product = Client.current.v1.products.retrieve(stripe_id)
      name = stripe_get(stripe_product, :name).to_s
      if name.blank?
        raise InvalidPrice, Copy.t("admin.alerts.stripe_product_missing", default: "That Stripe product was not found.")
      end

      stripe_product
    end

    def import_prices(product)
      list = Client.current.v1.prices.list(product: product.stripe_id, limit: 100)
      each_item(list).each { |stripe_price| UpsertPrice.call(stripe_price) }
      product.prices.reload
    end

    private

    def products_list
      Client.current.v1.products.list(active: true, limit: 100)
    end

    def price_summary(stripe_product_id)
      list = Client.current.v1.prices.list(product: stripe_product_id, active: true, limit: 100)
      each_item(list).filter_map { |stripe_price| summarize_price(stripe_price) }.join(", ")
    end

    def summarize_price(stripe_price)
      amount = Price.formatted_amount(stripe_get(stripe_price, :unit_amount), stripe_get(stripe_price, :currency))
      interval = interval_of(stripe_price)
      return amount if interval.blank?

      "#{amount}/#{interval}"
    end

    def interval_of(stripe_price)
      recurring = stripe_get(stripe_price, :recurring)
      return if recurring.blank?

      stripe_get(recurring, :interval).presence
    end

    def each_item(list)
      if list.respond_to?(:auto_paging_each)
        items = []
        list.auto_paging_each { |item| items << item }
        items
      else
        stripe_list_items(list)
      end
    end
  end
end
