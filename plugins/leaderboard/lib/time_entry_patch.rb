# frozen_string_literal: true

require_dependency 'time_entry'

module TimeEntryPatch
  def self.included(base)
    base.extend(ClassMethods)
    base.class_eval do
      validates :private_hours, :numericality => {:greater_than_or_equal_to => 0, :allow_nil => true, :message => :invalid}
      
      before_validation :set_hours_if_private_only
      
      safe_attributes(
        'private_hours',
        :if => lambda {|time_entry, user| user.admin?})
      
      def private_hours=(h)
        write_attribute :private_hours, (h.is_a?(String) ? (h.to_hours || h) : h)
      end

      def set_hours_if_private_only
        # If hours is blank but private_hours has a value, set hours to 0
        if (hours.blank? || hours.to_f == 0) && private_hours.present? && private_hours.to_f > 0
          self.hours = 0.0
        end
      end
    end
  end

  module ClassMethods
  end
end
