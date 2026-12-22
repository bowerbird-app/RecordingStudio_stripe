# frozen_string_literal: true

module RecordingStudioStripe
  class ResetWindow
    PERIODS = %w[week month year].freeze
    STEPS = {
      "week" => 1.week,
      "month" => 1.month,
      "year" => 1.year
    }.freeze

    attr_reader :starts_at, :ends_at

    def self.for(subscription:, reset_period:, now: Time.current)
      period = PERIODS.include?(reset_period.to_s) ? reset_period.to_s : "month"
      if subscription&.current_period_start && subscription.current_period_end
        anchored(
          period_start: subscription.current_period_start,
          period_end: subscription.current_period_end,
          reset_period: period,
          now: now
        )
      else
        calendar(period, now)
      end
    end

    def self.anchored(period_start:, period_end:, reset_period:, now:)
      step = STEPS.fetch(reset_period)
      window_start = period_start
      window_start += step while window_start + step <= now && window_start + step < period_end
      window_start = period_start if window_start < period_start
      window_end = [window_start + step, period_end].min
      new(starts_at: window_start, ends_at: window_end)
    end

    def self.calendar(reset_period, now)
      case reset_period
      when "week"
        new(starts_at: now.beginning_of_week, ends_at: now.end_of_week)
      when "year"
        new(starts_at: now.beginning_of_year, ends_at: now.end_of_year)
      else
        new(starts_at: now.beginning_of_month, ends_at: now.end_of_month)
      end
    end

    def initialize(starts_at:, ends_at:)
      @starts_at = starts_at
      @ends_at = ends_at
    end
  end
end
