# frozen_string_literal: true

class AddExpiryAndUsageToRecordingStudioStripeAllowancePurchases < ActiveRecord::Migration[8.1]
  def up
    add_column :recording_studio_stripe_allowance_purchases, :expires_at, :datetime
    add_column :recording_studio_stripe_allowance_purchases, :used_quantity, :bigint, null: false, default: 0
    add_index :recording_studio_stripe_allowance_purchases, :expires_at,
              name: "idx_rs_stripe_allowance_expires_at"

    execute <<~SQL.squish
      UPDATE recording_studio_stripe_allowance_purchases
      SET expires_at = purchased_at + INTERVAL '365 days'
      WHERE expires_at IS NULL
    SQL
  end

  def down
    remove_index :recording_studio_stripe_allowance_purchases, name: "idx_rs_stripe_allowance_expires_at"
    remove_column :recording_studio_stripe_allowance_purchases, :used_quantity
    remove_column :recording_studio_stripe_allowance_purchases, :expires_at
  end
end
