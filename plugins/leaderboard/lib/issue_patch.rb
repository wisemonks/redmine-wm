# frozen_string_literal: true

require_dependency 'issue'

module IssuePatch
  def self.included(base)
    base.extend(ClassMethods)
    base.class_eval do
      validates :private_estimated_hours, :numericality => {:greater_than_or_equal_to => 0, :allow_nil => true, :message => :invalid}
      
      safe_attributes(
        'private_estimated_hours',
        :if => lambda {|issue, user| user.admin?})
      
      def private_estimated_hours=(h)
        write_attribute :private_estimated_hours, (h.is_a?(String) ? (h.to_hours || h) : h)
      end

      def private_spent_hours
        @private_spent_hours ||= time_entries.sum(:private_hours) || 0.0
      end

      def total_private_spent_hours
        @total_private_spent_hours ||=
          if leaf?
            private_spent_hours
          else
            @total_private_spent_hours = self_and_descendants.joins(:time_entries).
              sum("#{TimeEntry.table_name}.private_hours").to_f || 0.0
          end
      end
    end
  end

  module ClassMethods
    def load_visible_private_spent_hours(issues, user=User.current)
      if issues.any? && user.admin?
        hours_by_issue_id = TimeEntry.where(issue_id: issues.map(&:id)).group(:issue_id).sum(:private_hours)
        issues.each do |issue|
          issue.instance_variable_set(:@private_spent_hours, hours_by_issue_id[issue.id] || 0.0)
        end
      end
    end

    def load_visible_total_private_spent_hours(issues, user=User.current)
      if issues.any? && user.admin?
        hours_by_issue_id = TimeEntry.joins(:issue).
          joins("JOIN #{Issue.table_name} parent ON parent.root_id = #{Issue.table_name}.root_id" +
                " AND parent.lft <= #{Issue.table_name}.lft AND parent.rgt >= #{Issue.table_name}.rgt").
          where("parent.id IN (?)", issues.map(&:id)).
          group("parent.id").
          sum("#{TimeEntry.table_name}.private_hours")
        issues.each do |issue|
          issue.instance_variable_set(:@total_private_spent_hours, hours_by_issue_id[issue.id] || 0.0)
        end
      end
    end
  end
end
