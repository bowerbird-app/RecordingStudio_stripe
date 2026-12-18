# frozen_string_literal: true

class AddListedToRecordingStudioStripeProducts < ActiveRecord::Migration[8.1]
  def up
    add_column :recording_studio_stripe_products, :listed, :boolean, null: false, default: false

    execute <<~SQL.squish
      UPDATE recording_studio_stripe_products
      SET listed = TRUE
      WHERE kind = 'plan' AND active = TRUE
    SQL
  end

  def down
    remove_column :recording_studio_stripe_products, :listed
  end
end
