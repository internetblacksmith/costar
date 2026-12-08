# frozen_string_literal: true

source "https://rubygems.org"

ruby ">= 4.0.0"

# Version Pinning Strategy:
# All gems are pinned to exact versions for production stability and reproducible builds.
# To update versions:
# 1. Run `bundle outdated` to see available updates
# 2. Update the version in this file
# 3. Run `bundle update <gem-name>` for specific gems
# 4. Run `bundle install` to update Gemfile.lock
# 5. Test thoroughly before deploying
# Last updated: 2026-12-08 (Ruby 4.0.10 + dependency updates)

# Core application dependencies
gem "activesupport", "8.1.4.1" # For cache and notifications
gem "concurrent-ruby", "1.3.8" # Thread-safe collections (asset version cache)
gem "connection_pool", "3.0.3" # Redis connection pooling
gem "dotenv", "3.2.0" # Environment variable loading (fallback)
gem "erubi", "1.13.1" # ERB engine with HTML auto-escaping
gem "json", "3.2.0" # JSON parsing
gem "logger", "1.7.0" # Logging
gem "net-http", "0.10.0" # HTTP client
gem "puma", "8.1.4" # Web server
gem "rack", "3.2.9" # Web server framework
gem "rack-attack", "6.8.0" # Rate limiting and security
gem "rack-ssl", "1.4.1" # HTTPS enforcement
gem "rackup", "2.3.1" # Rack server command
gem "redis", "6.1.1" # Redis client
gem "sentry-ruby", "7.3.0" # Error tracking and monitoring
gem "sinatra", "4.2.2" # Web framework
gem "sinatra-contrib", "4.2.2" # Sinatra extensions
gem "uri", "1.1.2" # URI parsing

group :development do
  gem "brakeman", "8.1.1" # Security scanner
  gem "bundle-audit", "0.2.0" # Dependency security scanner
  gem "filewatcher", "3.0.1" # Restarts the dev server on file changes (scripts/server)
  gem "kamal", "2.12.0" # Deployment tool
  gem "pry", "0.16.1" # Interactive debugger
  gem "rubocop", "1.93.0" # Code style and linting
end

group :test do
  gem "axe-core-rspec", "4.14.0" # Accessibility testing with axe-core
  gem "benchmark", "0.5.0" # Performance measurement
  gem "capybara", "3.40.0" # Browser simulation for Cucumber
  gem "cucumber", "12.0.1" # BDD testing framework
  gem "cuprite", "1.0" # Headless Chrome driver for Capybara
  gem "factory_bot", "6.7.0" # Test data factories
  gem "faker", "3.8.0" # Fake data generation
  gem "rack-test", "2.3.0" # Rack application testing
  gem "rspec", "3.13.2" # Testing framework
  gem "selenium-webdriver", "4.54.0" # Selenium WebDriver for browser testing
  gem "simplecov", "1.3.2" # Code coverage analysis
  gem "vcr", "6.4.1" # Record and replay HTTP interactions
  gem "webmock", "4.4.0" # HTTP request stubbing
end

group :development, :test do
  gem "pry-byebug", "3.12.0" # Debugging with breakpoints
end
