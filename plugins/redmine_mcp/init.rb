Redmine::Plugin.register :redmine_mcp do
  name 'Redmine MCP Plugin'
  author 'WiseMonks'
  description 'Model Context Protocol server for Redmine API integration with AI agents'
  version '1.0.0'
  url 'https://github.com/wisemonks/redmine-mcp'
  author_url 'https://wisemonks.com'

  settings default: { 'enabled' => true },
           partial: 'settings/redmine_mcp_settings'
end
