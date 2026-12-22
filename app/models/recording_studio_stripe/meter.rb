# frozen_string_literal: true

module RecordingStudioStripe
  class Meter < ApplicationRecord
    self.table_name = "recording_studio_stripe_meters"

    has_many :usage_entries, class_name: "RecordingStudioStripe::UsageEntry", dependent: :delete_all
    has_many :allowance_purchases, class_name: "RecordingStudioStripe::AllowancePurchase", dependent: :delete_all

    validates :name, presence: true, uniqueness: true
    validates :label, presence: true

    def unit
      self.class.configured_unit(name)
    end

    def self.configured_unit(name)
      attrs = RecordingStudioStripe.configuration.meters.to_h.stringify_keys[name.to_s]
      attrs.to_h.stringify_keys["unit"].to_s.strip.presence
    end

    def self.named(name)
      find_by(name: name.to_s)
    end

    def self.fetch(name)
      named(name) || raise(ArgumentError, "Unknown meter #{name}")
    end

    def self.sync_from_config!
      declared = RecordingStudioStripe.configuration.meters.to_h.stringify_keys
      declared.each_key { |name| ensure_named!(name) }
      extras = declared.empty? ? all : where.not(name: declared.keys)
      extras.find_each { |meter| drop_undeclared!(meter) }
      all
    end

    def self.ensure_named!(name)
      attrs = RecordingStudioStripe.configuration.meters.stringify_keys[name.to_s] || {}
      record = find_or_initialize_by(name: name.to_s)
      record.label = attrs["label"].presence || name.to_s.tr("_", " ").capitalize
      record.save!
      record
    end

    def self.drop_undeclared!(meter)
      transaction do
        Price.drop_meter_keys!(meter.name)
        Product.drop_meter_keys!(meter.name)
        Product.drop_plan_card_token!("meter:#{meter.name}")
        meter.destroy!
      end
    end
    private_class_method :drop_undeclared!
  end
end
