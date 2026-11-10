require_relative '../test_helper'

class LeaderboardTimeEntryPolicyTest < ActiveSupport::TestCase
  fixtures :projects, :users, :issues, :enumerations, :time_entries,
           :members, :roles, :member_roles, :enabled_modules,
           :trackers, :issue_statuses, :projects_trackers

  setup do
    @zone = ActiveSupport::TimeZone['Europe/Vilnius']
    travel_to @zone.local(2026, 11, 10, 12)
    @user = User.find(2)
    @day = Date.new(2026, 11, 10)
  end

  teardown do
    travel_back
  end

  def test_default_limit_and_multiple_entries
    assert_equal 8, @user.daily_time_entry_limit
    TimeEntry.generate!(:user => @user, :spent_on => @day, :hours => 6)
    assert TimeEntry.generate(:user => @user, :spent_on => @day, :hours => 2).save
    assert_not TimeEntry.generate(:user => @user, :spent_on => @day, :hours => 0.01).save
  end

  def test_individual_limit_overrides_global_setting
    admin = User.find(1)
    admin.stubs(:mail).returns('arturas@wisemonks.com')
    with_current_user admin do
      @user.update!(:daily_time_entry_limit => 120)
    end
    with_settings :timelog_max_hours_per_day => '8' do
      assert TimeEntry.generate(:user => @user, :spent_on => @day, :hours => 110).save
    end
  end

  def test_only_today_is_allowed
    [-1, 1].each do |offset|
      entry = TimeEntry.generate(:user => @user, :spent_on => @day + offset, :hours => 1)
      assert_not entry.save
      assert entry.errors[:spent_on].present?
    end
  end

  def test_weekends_and_outside_working_hours_are_rejected
    [[2026, 11, 14, 12, 0], [2026, 11, 15, 12, 0],
     [2026, 11, 10, 5, 59], [2026, 11, 10, 20, 0]].each do |parts|
      travel_to @zone.local(*parts)
      entry = TimeEntry.generate(:user => @user, :spent_on => @zone.today, :hours => 1)
      assert_not entry.save
      assert entry.errors[:base].present?
    end
  end

  def test_working_hours_boundaries
    [[6, 0], [19, 59]].each do |hour, minute|
      travel_to @zone.local(2026, 11, 10, hour, minute)
      assert TimeEntry.generate(:user => @user, :spent_on => @day, :hours => 1).save
    end
  end

  def test_date_change_cannot_bypass_limit
    existing = TimeEntry.generate!(:user => @user, :spent_on => @day, :hours => 8)
    existing.update_columns(:spent_on => @day - 1)
    TimeEntry.generate!(:user => @user, :spent_on => @day, :hours => 8)
    existing.spent_on = @day
    assert_not existing.save
  end

  def test_user_change_cannot_bypass_limit
    TimeEntry.generate!(:user => @user, :spent_on => @day, :hours => 8)
    entry = TimeEntry.generate!(:user_id => 1, :spent_on => @day, :hours => 1)
    entry.user = @user
    entry.author = @user
    assert_not entry.save
    assert entry.errors[:base].present?
  end

  def test_updating_entry_does_not_count_it_twice
    entry = TimeEntry.generate!(:user => @user, :spent_on => @day, :hours => 8)
    entry.comments = 'Updated'
    assert entry.save
  end

  def test_limit_is_rechecked_with_current_database_value_before_save
    entry = TimeEntry.generate(:user => @user, :spent_on => @day, :hours => 8)
    assert entry.valid?
    User.where(:id => @user.id).update_all(:daily_time_entry_limit => 4)
    assert_not entry.save
    assert entry.errors[:base].present?
  end

  def test_limit_is_enforced_even_when_validation_is_skipped
    TimeEntry.generate!(:user => @user, :spent_on => @day, :hours => 8)
    entry = TimeEntry.generate(:user => @user, :spent_on => @day, :hours => 1)
    assert_not entry.save(:validate => false)
    assert entry.errors[:base].present?
  end

  def test_limits_must_be_positive
    [nil, 0, -1, 'invalid'].each do |limit|
      @user.daily_time_entry_limit = limit
      assert_not @user.valid?
      assert @user.errors[:daily_time_entry_limit].present?
    end
  end

  def test_other_users_and_admins_cannot_assign_limit
    [@user, User.find(1)].each do |actor|
      @user.send(:safe_attributes=, {'daily_time_entry_limit' => '120'}, actor)
      assert_equal 8, @user.daily_time_entry_limit
      assert_not actor.can_manage_daily_time_entry_limits?
    end
  end

  def test_both_approved_admins_can_change_limits
    %w[arturas@wisemonks.com rytis@wisemonks.com].each_with_index do |mail, index|
      admin = User.find(1)
      admin.stubs(:mail).returns(mail)
      with_current_user admin do
        @user.send(:safe_attributes=, {'daily_time_entry_limit' => (120 + index).to_s}, admin)
        assert_equal 120 + index, @user.daily_time_entry_limit
        assert @user.save
      end
    end
  end

  def test_allowlisted_email_without_admin_role_is_not_authorized
    @user.stubs(:mail).returns('arturas@wisemonks.com')
    assert_not @user.can_manage_daily_time_entry_limits?
  end

  def test_direct_assignment_is_blocked_for_other_admins
    with_current_user User.find(1) do
      @user.daily_time_entry_limit = 120
      assert_not @user.save
      assert @user.errors[:daily_time_entry_limit].present?
      assert_equal 8, @user.reload.daily_time_entry_limit
    end
  end

  def test_skipping_validation_does_not_bypass_permission
    with_current_user User.find(1) do
      @user.daily_time_entry_limit = 120
      assert_not @user.save(:validate => false)
      assert_equal 8, @user.reload.daily_time_entry_limit
    end
  end

  def test_unrelated_user_changes_remain_allowed
    with_current_user User.find(1) do
      @user.firstname = 'Changed'
      assert @user.save
    end
  end
end
