require_relative 'lib/issue_patch'
require_relative 'lib/journal_patch'
require_relative 'lib/time_entry_patch'
require_relative 'lib/time_entry_query_patch'

Redmine::Plugin.register :leaderboard do
  name 'Leaderboard plugin'
  author 'Author name'
  description 'This is a plugin for Redmine'
  version '0.0.1'
  url 'http://example.com/path/to/plugin'
  author_url 'http://example.com/about'

  project_module :budgets do
    permission :view_budgets, { budgets: [:index] }, require: :admin
    permission :add_budget, { budgets: [:new, :create] }, require: :admin
    permission :edit_budget, { budgets: [:edit, :update] }, require: :admin
    permission :delete_budget, { budgets: [:destroy] }, require: :admin
  end


  menu :project_menu, :budgets, { controller: 'budgets', action: 'index' },
       caption: 'Budgets',
       after: :settings,
       param: :project_id,
       if: proc { |_project| 
        User.current.admin? && User.current.mail.in?(['arturas@wisemonks.com', 'rytis@wisemonks.com'])
      }
end

Proc.new do
  Redmine::Helpers::Calendar.send(:include, CalendarPatch)
  Issue.send(:include, IssuePatch)
  Journal.send(:include, JournalPatch)
  TimeEntry.send(:include, TimeEntryPatch)
  TimeEntryQuery.send(:include, TimeEntryQueryPatch)
end.call