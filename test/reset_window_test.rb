# frozen_string_literal: true

require "test_helper"

class ResetWindowTest < Minitest::Test
  Subscription = Struct.new(:current_period_start, :current_period_end, keyword_init: true)

  def test_month_reset_on_a_monthly_period_uses_the_billing_window
    start_at = Time.utc(2026, 3, 10, 12)
    subscription = Subscription.new(current_period_start: start_at, current_period_end: start_at + 1.month)
    window = RecordingStudioStripe::ResetWindow.for(
      subscription: subscription,
      reset_period: "month",
      now: start_at + 5.days
    )

    assert_equal start_at, window.starts_at
    assert_equal start_at + 1.month, window.ends_at
  end

  def test_week_reset_steps_inside_a_monthly_period
    start_at = Time.utc(2026, 3, 1)
    subscription = Subscription.new(current_period_start: start_at, current_period_end: start_at + 1.month)
    window = RecordingStudioStripe::ResetWindow.for(
      subscription: subscription,
      reset_period: "week",
      now: start_at + 10.days
    )

    assert_equal start_at + 1.week, window.starts_at
    assert_equal start_at + 2.weeks, window.ends_at
  end

  def test_last_week_window_clamps_to_period_end
    start_at = Time.utc(2026, 3, 1)
    period_end = start_at + 1.month
    subscription = Subscription.new(current_period_start: start_at, current_period_end: period_end)
    window = RecordingStudioStripe::ResetWindow.for(
      subscription: subscription,
      reset_period: "week",
      now: start_at + 30.days
    )

    assert_equal start_at + 4.weeks, window.starts_at
    assert_equal period_end, window.ends_at
  end

  def test_month_reset_on_an_annual_period_steps_by_month
    start_at = Time.utc(2026, 1, 15)
    subscription = Subscription.new(current_period_start: start_at, current_period_end: start_at + 1.year)
    window = RecordingStudioStripe::ResetWindow.for(
      subscription: subscription,
      reset_period: "month",
      now: Time.utc(2026, 3, 20)
    )

    assert_equal Time.utc(2026, 3, 15), window.starts_at
    assert_equal Time.utc(2026, 4, 15), window.ends_at
  end

  def test_periodless_subscription_uses_the_calendar_month
    now = Time.utc(2026, 6, 18, 9)
    window = RecordingStudioStripe::ResetWindow.for(subscription: nil, reset_period: "month", now: now)

    assert_equal now.beginning_of_month, window.starts_at
    assert_equal now.end_of_month, window.ends_at
  end

  def test_unknown_reset_period_falls_back_to_month
    now = Time.utc(2026, 6, 18, 9)
    window = RecordingStudioStripe::ResetWindow.for(subscription: nil, reset_period: "fortnight", now: now)

    assert_equal now.beginning_of_month, window.starts_at
  end
end
