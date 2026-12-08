# frozen_string_literal: true

# Simple, thread-safe circuit breaker for API resilience.
#
# - closed:    calls run; expected errors are counted and the circuit opens
#              once the failure threshold is reached.
# - open:      calls are rejected with CircuitOpenError until the recovery
#              timeout has passed.
# - half_open: exactly one call (the probe) runs; every other caller is
#              rejected until the probe finishes. The probe's outcome closes
#              or re-opens the circuit.
#
# Only errors listed in expected_errors (all errors when the list is empty)
# count as failures. Any other error means the service answered, so it never
# opens the circuit.
class SimpleCircuitBreaker
  class CircuitOpenError < StandardError; end

  def initialize(failure_threshold: 5, recovery_timeout: 60, expected_errors: [])
    @failure_threshold = failure_threshold
    @recovery_timeout = recovery_timeout
    @expected_errors = expected_errors
    @mutex = Mutex.new
    reset!
  end

  def state
    @mutex.synchronize { @state }
  end

  def failure_count
    @mutex.synchronize { @failure_count }
  end

  def last_failure_time
    @mutex.synchronize { @last_failure_time }
  end

  def next_attempt_time
    @mutex.synchronize do
      next nil unless @state == :open && @last_failure_time

      @last_failure_time + @recovery_timeout
    end
  end

  def call
    probing = enter
    outcome = :aborted

    begin
      result = yield
      outcome = :success
      result
    rescue StandardError => e
      outcome = expected_error?(e) ? :failure : :answered
      raise
    ensure
      record(outcome, probing)
    end
  end

  def reset!
    @mutex.synchronize { close }
  end

  private

  # Decides whether this call may run. Returns true when it is the single
  # probe of a half-open circuit.
  def enter
    @mutex.synchronize do
      case @state
      when :closed
        false
      when :open
        raise CircuitOpenError, "Circuit breaker is open" unless time_to_retry?

        @state = :half_open
        true
      else
        raise CircuitOpenError, "Circuit breaker is half-open: a probe is in flight"
      end
    end
  end

  def record(outcome, probing)
    @mutex.synchronize do
      case outcome
      when :success
        close
      when :answered
        close if probing
      when :failure
        register_failure(probing)
      else
        # The block was abandoned without a result (e.g. the thread was
        # killed). A probe must not leave the circuit stuck half-open.
        register_failure(probing) if probing
      end
    end
  end

  def register_failure(probing)
    @failure_count += 1
    @last_failure_time = Time.now
    @state = :open if probing || @failure_count >= @failure_threshold
  end

  def close
    @state = :closed
    @failure_count = 0
    @last_failure_time = nil
  end

  def expected_error?(error)
    return true if @expected_errors.empty?

    @expected_errors.any? { |expected| error.is_a?(expected) }
  end

  def time_to_retry?
    return false unless @last_failure_time

    Time.now - @last_failure_time > @recovery_timeout
  end
end
