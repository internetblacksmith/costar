# frozen_string_literal: true

require "spec_helper"

RSpec.describe SimpleCircuitBreaker do
  subject(:breaker) do
    described_class.new(failure_threshold: 2, recovery_timeout: 60, expected_errors: [TMDBServiceError])
  end

  before do
    # spec_helper replaces #call for most of the suite; this file tests the real one
    allow_any_instance_of(described_class).to receive(:call).and_call_original
  end

  def fail_once
    breaker.call { raise TMDBServiceError }
  rescue TMDBServiceError
    nil
  end

  def open_circuit
    2.times { fail_once }
  end

  def elapse_recovery_timeout
    allow(Time).to receive(:now).and_return(Time.now + 61)
  end

  it "returns the block's value while closed" do
    expect(breaker.call { :ok }).to eq(:ok)
    expect(breaker.state).to eq(:closed)
  end

  it "opens after the failure threshold and rejects further calls" do
    open_circuit

    expect(breaker.state).to eq(:open)
    expect { breaker.call { :ok } }.to raise_error(described_class::CircuitOpenError)
  end

  it "ignores errors that are not expected" do
    5.times do
      expect { breaker.call { raise TMDBNotFoundError } }.to raise_error(TMDBNotFoundError)
    end

    expect(breaker.state).to eq(:closed)
    expect(breaker.failure_count).to eq(0)
  end

  it "resets the failure count after a success" do
    fail_once
    breaker.call { :ok }

    expect(breaker.failure_count).to eq(0)
  end

  context "when the recovery timeout has passed" do
    before do
      open_circuit
      elapse_recovery_timeout
    end

    it "closes when the probe succeeds" do
      expect(breaker.call { :ok }).to eq(:ok)
      expect(breaker.state).to eq(:closed)
    end

    it "re-opens when the probe fails" do
      fail_once

      expect(breaker.state).to eq(:open)
    end

    it "closes when the probe gets an answer that is not a failure" do
      expect { breaker.call { raise TMDBNotFoundError } }.to raise_error(TMDBNotFoundError)

      expect(breaker.state).to eq(:closed)
    end

    it "lets only one probe through at a time" do
      probe_started = Queue.new
      release_probe = Queue.new
      probe = Thread.new do
        breaker.call do
          probe_started << true
          release_probe.pop
          :ok
        end
      end
      probe_started.pop

      expect { breaker.call { :second } }.to raise_error(described_class::CircuitOpenError)

      release_probe << true
      expect(probe.value).to eq(:ok)
      expect(breaker.state).to eq(:closed)
    end
  end

  it "does not lose failures under concurrent callers" do
    counting = described_class.new(failure_threshold: 1_000, expected_errors: [TMDBServiceError])

    Array.new(8) do
      Thread.new do
        50.times do
          counting.call { raise TMDBServiceError }
        rescue TMDBServiceError
          nil
        end
      end
    end.each(&:join)

    expect(counting.failure_count).to eq(400)
  end
end
