module Validatable
  module TimeEntryValidatable
    extend ActiveSupport::Concern

    included do
      validate :validate_logging_window
      validate :validate_daily_time_entry_limit
      before_save :enforce_time_entry_policy
    end

    private

    def validate_logging_window
      now = Time.current.in_time_zone('Europe/Vilnius')
      errors.add(:spent_on, I18n.t(:error_time_entry_today_only)) if spent_on && spent_on != now.to_date
      if now.saturday? || now.sunday? || now.hour < 6 || now.hour >= 20
        errors.add(:base, I18n.t(:error_time_entry_working_hours))
      end
    end

    def validate_daily_time_entry_limit(locked_user = nil)
      owner = locked_user || user
      return unless owner && hours && spent_on

      entries = TimeEntry.where(:user_id => user_id, :spent_on => spent_on).where.not(:id => id)
      logged_hours = locked_user ? entries.lock.pluck(:hours).sum.to_f : entries.sum(:hours).to_f
      max_hours = owner.daily_time_entry_limit.to_f
      if logged_hours + hours > max_hours
        errors.add(:base, I18n.t(:error_exceeds_maximum_hours_per_day,
                                :logged_hours => format_hours(logged_hours),
                                :max_hours => format_hours(max_hours)))
      end
    end

    def enforce_time_entry_policy
      locked_user = User.where(:id => user_id).lock.first
      validate_logging_window
      validate_daily_time_entry_limit(locked_user)
      throw(:abort) if errors.any?
    end
  end
end
