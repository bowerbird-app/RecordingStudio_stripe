# frozen_string_literal: true

require "test_helper"

class MeterAllowancesTest < ActiveSupport::TestCase
  setup do
    RecordingStudioStripe::SeedDemoCatalog.call
    @workspace = Workspace.create!(name: "Allowances #{SecureRandom.hex(4)}")
    @root = RecordingStudio.create_root_recording!(@workspace, actor: root_actor)
  end

  test "included usage comes from the product and resets with the nominated window" do
    product = plan_product(included: 100, reset: "week")
    price = plan_price(product, interval: "month")
    start_at = 10.days.ago
    subscribe(price, start_at: start_at, end_at: start_at + 1.month)
    meter = tokens

    meter.record(40, recorded_at: start_at + 1.day)
    assert_equal 100, meter.included
    assert_equal 0, meter.usage
    assert_equal 100, meter.remaining

    meter.record(25)
    assert_equal 25, meter.usage
    assert_equal 75, meter.remaining
  end

  test "spend burns included usage before fifo packs" do
    product = plan_product(included: 50, reset: "month")
    subscribe(plan_price(product), start_at: 1.day.ago, end_at: 29.days.from_now)
    older = buy_pack(quantity: 30, expires_at: 10.days.from_now, purchased_at: 2.days.ago)
    newer = buy_pack(quantity: 40, expires_at: 40.days.from_now, purchased_at: 1.day.ago)

    tokens.spend(70)

    assert_equal 20, older.reload.used_quantity
    assert_equal 0, newer.reload.used_quantity
    assert_equal 50, tokens.remaining
    assert_equal 70, tokens.purchased
  end

  test "expired packs do not count toward remaining" do
    product = plan_product(included: 10, reset: "month")
    subscribe(plan_price(product), start_at: 1.day.ago, end_at: 29.days.from_now)
    buy_pack(quantity: 80, expires_at: 1.hour.ago, purchased_at: 400.days.ago)

    assert_equal 0, tokens.purchased
    assert_equal 10, tokens.remaining
    assert_raises(RecordingStudioStripe::MeterLimitReached) { tokens.spend(11) }
  end

  test "apply allowance stamps expiry from the price" do
    pack = RecordingStudioStripe::Price.one_time.find_by!("metadata ->> 'allowance' = '5000000'")
    pack.update!(metadata: pack.metadata.merge("expiry_days" => "90"))
    purchased_at = Time.current.change(usec: 0)
    purchase = RecordingStudioStripe::ApplyAllowance.call(
      root_recording: @root,
      price: pack,
      purchased_at: purchased_at
    )

    assert_equal purchased_at + 90.days, purchase.expires_at
    assert_equal 0, purchase.used_quantity
  end

  test "a lost dispute still revokes unused credits on a frozen pack" do
    product = plan_product(included: 0, reset: "month")
    subscribe(plan_price(product), start_at: 1.day.ago, end_at: 29.days.from_now)
    purchase = buy_pack(quantity: 40, expires_at: 30.days.from_now, purchased_at: Time.current)
    purchase.update!(credits_frozen: true)

    RecordingStudioStripe::AllowanceCreditRevocation.revoke_unused!(purchase)

    purchase.reload
    assert_equal 40, purchase.credits_revoked
    assert_equal 0, purchase.credit_shortfall
  end

  test "blank pack expiry defaults to 365 days" do
    pack = RecordingStudioStripe::Price.one_time.find_by!("metadata ->> 'allowance' = '5000000'")
    pack.update!(metadata: pack.metadata.except("expiry_days"))

    assert_equal 365, pack.expiry_days
  end

  private

  def tokens
    @workspace.billing.meter(:ai_tokens)
  end

  def plan_product(included:, reset:)
    RecordingStudioStripe::CreateProduct.call(
      name: "Window #{SecureRandom.hex(3)}",
      kind: "plan",
      subscription_type: "studio",
      included: { "ai_tokens" => included.to_s },
      resets: { "ai_tokens" => reset }
    )
  end

  def plan_price(product, interval: "month")
    RecordingStudioStripe::CreatePrice.call(
      product: product,
      unit_amount: 1_000,
      interval: interval
    )
  end

  def subscribe(price, start_at:, end_at:)
    RecordingStudioStripe::ApplySubscription.call(
      root_recording: @root,
      price: price,
      email: "allowances@example.com",
      current_period_start: start_at,
      current_period_end: end_at
    )
  end

  def buy_pack(quantity:, expires_at:, purchased_at:)
    RecordingStudioStripe::AllowancePurchase.create!(
      root_recording_id: @root.id,
      meter: RecordingStudioStripe::Meter.fetch("ai_tokens"),
      quantity: quantity,
      purchased_at: purchased_at,
      expires_at: expires_at,
      used_quantity: 0,
      subscription_type: "studio",
      status: RecordingStudioStripe::AllowancePurchase::STATUS_ACTIVE
    )
  end
end
