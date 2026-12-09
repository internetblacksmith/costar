# frozen_string_literal: true

require "spec_helper"

# Rack::Attack counts requests in an ActiveSupport memory store in development,
# and in production when Redis cannot be reached. The store only works once
# ActiveSupport's core is loaded; requiring "active_support/cache" alone leaves
# it raising NameError on the first counted request.
RSpec.describe "Rack::Attack memory cache" do
  it "can count a request in a fresh process that loads only what the app loads" do
    script = <<~SCRIPT
      require "bundler/setup"
      #{File.read("config/rack_attack.rb")[/^require "active_support.*?(?=^require_relative)/m]}
      store = ActiveSupport::Cache::MemoryStore.new
      print store.increment("rack::attack:test", 1, expires_in: 60)
    SCRIPT

    output = IO.popen([RbConfig.ruby, "-e", script], err: %i[child out], &:read)

    expect(output).to eq("1")
  end
end
