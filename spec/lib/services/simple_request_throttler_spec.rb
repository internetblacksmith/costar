# frozen_string_literal: true

require "spec_helper"

RSpec.describe SimpleRequestThrottler do
  subject(:throttler) { described_class.new(max_requests: 2, window_size: 0.3) }

  it "returns the block's value" do
    expect(throttler.throttle { :done }).to eq(:done)
  end

  it "runs requests immediately while under the limit" do
    started = Time.now
    2.times { throttler.throttle { nil } }

    expect(Time.now - started).to be < 0.2
    expect(throttler.status[:recent_requests]).to eq(2)
  end

  it "delays a request that would exceed the limit until the window frees up" do
    2.times { throttler.throttle { nil } }

    started = Time.now
    throttler.throttle { nil }

    expect(Time.now - started).to be >= 0.25
  end

  it "re-raises errors from the block" do
    expect { throttler.throttle { raise TMDBServiceError } }.to raise_error(TMDBServiceError)
  end

  it "does not hold its lock while a caller is waiting for a slot" do
    slow = described_class.new(max_requests: 1, window_size: 2)
    slow.throttle { nil }
    waiter = Thread.new { slow.throttle { :late } }
    sleep 0.1 # let the waiter reach its sleep

    started = Time.now
    status = slow.status

    expect(Time.now - started).to be < 0.5
    expect(status[:recent_requests]).to eq(1)
  ensure
    waiter&.kill
  end

  it "never lets more than the limit through per window under concurrency" do
    strict = described_class.new(max_requests: 3, window_size: 0.4)
    stamps = Queue.new

    Array.new(9) { Thread.new { strict.throttle { stamps << Time.now } } }.each(&:join)

    times = Array.new(stamps.size) { stamps.pop }.sort
    times.each_cons(4) { |window| expect(window.last - window.first).to be >= 0.4 }
  end
end
