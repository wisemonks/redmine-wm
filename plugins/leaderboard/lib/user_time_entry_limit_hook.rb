class UserTimeEntryLimitHook < Redmine::Hook::ViewListener
  render_on :view_users_form, :partial => 'users/daily_time_entry_limit'
end
