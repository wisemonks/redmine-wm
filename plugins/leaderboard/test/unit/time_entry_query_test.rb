# frozen_string_literal: true

require_relative '../test_helper'

class LeaderboardTimeEntryQueryTest < ActiveSupport::TestCase
  fixtures :issues, :projects, :users,
           :members, :roles, :member_roles,
           :trackers, :issue_statuses,
           :projects_trackers,
           :enabled_modules

  setup do
    travel_to ActiveSupport::TimeZone['Europe/Vilnius'].local(2026, 11, 10, 12)
  end

  teardown do
    travel_back
  end

  def test_totals_for_issue_estimated_hours
    issue = Issue.generate!(:estimated_hours => 5.5)
    issue.update_columns(:private_estimated_hours => 2.25)
    TimeEntry.generate!(:issue => issue, :hours => 1.0)

    with_current_user User.find(2) do
      query = TimeEntryQuery.new

      assert_equal 5.5, query.total_for(:"issue.estimated_hours")
      assert_equal 2.25, query.total_for(:"issue.private_estimated_hours")
    end
  end
end
