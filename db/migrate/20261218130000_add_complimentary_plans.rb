# frozen_string_literal: true

class AddComplimentaryPlans < ActiveRecord::Migration[8.1]
  def change
    change_column_null :recording_studio_stripe_products, :stripe_id, true
    change_column_null :recording_studio_stripe_prices, :stripe_id, true
    change_column_null :recording_studio_stripe_subscriptions, :stripe_id, true
    change_column_null :recording_studio_stripe_subscriptions, :customer_id, true

    add_column :recording_studio_stripe_products, :complimentary, :boolean, default: false, null: false
    add_column :recording_studio_stripe_subscriptions, :complimentary, :boolean, default: false, null: false
  end
end
