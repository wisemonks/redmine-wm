module Validatable
  module UserValidatable
    extend ActiveSupport::Concern

    included do
      validates :daily_time_entry_limit, :numericality => {:greater_than => 0, :less_than => 100_000}
      validate :validate_daily_time_entry_limit_permission
      before_save :enforce_daily_time_entry_limit_permission
    end

    private

    def validate_daily_time_entry_limit_permission
      return unless daily_time_entry_limit_changed?
      return if new_record? && daily_time_entry_limit == 8
      return if User.current.can_manage_daily_time_entry_limits?

      errors.add(:daily_time_entry_limit, :invalid)
    end

    def enforce_daily_time_entry_limit_permission
      validate_daily_time_entry_limit_permission
      throw(:abort) if errors[:daily_time_entry_limit].present?
    end
  end
end
