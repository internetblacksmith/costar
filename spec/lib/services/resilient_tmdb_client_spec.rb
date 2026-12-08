# frozen_string_literal: true

require "spec_helper"

RSpec.describe ResilientTMDBClient do
  let(:api_key) { "test_api_key" }
  let(:cache_manager) { instance_double(CacheManager) }
  let(:client) { described_class.new(api_key: api_key, cache: cache_manager) }

  before do |example|
    # Force production mode for these tests to test circuit breaker functionality
    # Skip ENV stubbing for VCR tests that need real API key
    allow(ENV).to receive(:[]).with("RACK_ENV").and_return("production") unless example.metadata[:vcr]

    # Reset circuit breaker state between tests
    client.instance_variable_get(:@circuit_breaker).reset!

    # Force test_mode to false for these specific tests
    client.instance_variable_set(:@test_mode, false)

    # spec_helper stubs retries and the circuit breaker out for every non-VCR
    # example. This file is where they are tested, so use the real ones here
    # (with sleep stubbed so backoff does not slow the suite down).
    allow_any_instance_of(SimpleCircuitBreaker).to receive(:call).and_call_original
    allow_any_instance_of(described_class).to receive(:with_retries).and_call_original
    allow(client).to receive(:sleep)
  end

  describe "#initialize" do
    it "sets up circuit breaker with correct configuration" do
      expect(client).to be_healthy
      expect(client.circuit_breaker_status[:state]).to eq("closed")
    end
  end

  describe "#healthy?" do
    it "returns true when circuit breaker is closed" do
      expect(client.healthy?).to be true
    end
  end

  describe "#circuit_breaker_status" do
    it "returns circuit breaker state information" do
      status = client.circuit_breaker_status

      expect(status).to include(:state, :failure_count, :last_failure_time, :next_attempt_time)
      expect(status[:state]).to eq("closed")
      expect(status[:failure_count]).to eq(0)
    end
  end

  describe "#request" do
    context "with successful API response" do
      it "returns parsed JSON data", vcr: { cassette_name: "resilient_client_successful_search" } do
        # Use real TMDB API key for VCR recording
        real_client = described_class.new(api_key: ENV.fetch("TMDB_API_KEY", nil))
        # Force production mode and reset circuit breaker for this client
        real_client.instance_variable_set(:@test_mode, false)
        real_client.instance_variable_get(:@circuit_breaker).reset!

        result = real_client.request("search/person", { query: "test" })

        expect(result).to have_key("results")
        expect(result["results"]).to be_an(Array)
      end

      it "logs successful request", vcr: { cassette_name: "resilient_client_logging_test" } do
        expect(StructuredLogger).to receive(:info).with(
          "TMDB API Success",
          hash_including(type: "api_success", endpoint: "search/person")
        ).at_least(:once)

        # Use real TMDB API key for VCR recording
        real_client = described_class.new(api_key: ENV.fetch("TMDB_API_KEY", nil))
        real_client.instance_variable_set(:@test_mode, false)
        real_client.instance_variable_get(:@circuit_breaker).reset!

        real_client.request("search/person", { query: "test" })
      end
    end

    context "with API timeouts" do
      it "raises a TMDBTimeoutError" do
        stub_request(:get, /api\.themoviedb\.org/)
          .to_timeout

        expect { client.request("test") }.to raise_error(TMDBTimeoutError, /Request timeout/)
      end

      it "logs timeout errors appropriately" do
        stub_request(:get, /api\.themoviedb\.org/)
          .to_timeout

        expect(StructuredLogger).to receive(:error).with(
          "TMDB API Error",
          hash_including(
            type: "api_error",
            error_type: "timeout",
            endpoint: "test"
          )
        ).at_least(:once)

        expect { client.request("test") }.to raise_error(TMDBTimeoutError, /Request timeout/)
      end
    end

    context "with HTTP errors" do
      it "handles 500 errors and raises TMDBServiceError" do
        stub_request(:get, /api\.themoviedb\.org/)
          .to_return(status: 500, body: "Internal Server Error")

        expect { client.request("search/person") }.to raise_error(TMDBServiceError, /TMDB service error/)
      end

      it "handles 404 errors and raises TMDBNotFoundError" do
        stub_request(:get, /api\.themoviedb\.org/)
          .to_return(status: 404, body: "Not Found")

        expect { client.request("person/123") }.to raise_error(TMDBNotFoundError, /Resource not found/)
      end
    end

    context "with JSON parsing errors" do
      it "handles invalid JSON response" do
        stub_request(:get, /api\.themoviedb\.org/)
          .to_return(status: 200, body: "invalid json")

        expect { client.request("search/person") }.to raise_error(TMDBError, "Invalid JSON response from TMDB")
      end
    end

    context "with missing API key" do
      it "raises TMDBError for missing API key" do
        # Create a client with empty API key
        client_without_key = described_class.new(api_key: "")
        expect { client_without_key.request("search/person") }.to raise_error(TMDBError, "TMDB API key not configured")
      end
    end

    context "when the connection fails after it is opened" do
      before { allow(client).to receive(:sleep) }

      it "turns a read timeout into a TMDBTimeoutError" do
        stub_request(:get, /api\.themoviedb\.org/).to_raise(Net::ReadTimeout)

        expect { client.request("search/person") }.to raise_error(TMDBTimeoutError)
      end

      it "turns a refused connection into a TMDBServiceError" do
        stub_request(:get, /api\.themoviedb\.org/).to_raise(Errno::ECONNREFUSED)

        expect { client.request("search/person") }.to raise_error(TMDBServiceError, /Network error/)
      end

      it "counts network failures towards the circuit breaker" do
        stub_request(:get, /api\.themoviedb\.org/).to_raise(Net::ReadTimeout)

        expect { client.request("search/person") }.to raise_error(TMDBTimeoutError)
        expect(client.circuit_breaker_status[:failure_count]).to eq(1)
      end
    end

    context "circuit breaker behavior" do
      it "raises instead of fabricating data when the circuit is open" do
        circuit_breaker = client.instance_variable_get(:@circuit_breaker)
        allow(circuit_breaker).to receive(:call).and_raise(SimpleCircuitBreaker::CircuitOpenError)

        expect { client.request("search/person") }.to raise_error(TMDBServiceError, /temporarily unavailable/)
      end

      it "does not count a 404 as a failure" do
        stub_request(:get, /api\.themoviedb\.org/).to_return(status: 404, body: "Not Found")

        10.times do
          expect { client.request("person/999999999") }.to raise_error(TMDBNotFoundError)
        end

        expect(client.circuit_breaker_status).to include(state: "closed", failure_count: 0)
        expect(client).to be_healthy
      end

      it "opens after repeated server errors" do
        allow(client).to receive(:sleep)
        stub_request(:get, /api\.themoviedb\.org/).to_return(status: 503)

        ResilientTMDBClient::CIRCUIT_BREAKER_THRESHOLD.times do
          expect { client.request("search/person") }.to raise_error(TMDBServiceError)
        end

        expect(client).not_to be_healthy
      end
    end
  end

  describe "retry mechanism" do
    it "retries failed requests with exponential backoff" do
      # Mock the sleep method to speed up test execution
      allow(client).to receive(:sleep)

      # Test that retries happen by stubbing all requests to fail
      stub_request(:get, /api\.themoviedb\.org/)
        .to_return(status: 500)

      # Should retry and then raise error after all retries exhausted
      expect { client.request("test") }.to raise_error(TMDBServiceError, /TMDB service error/)

      expect(a_request(:get, /api\.themoviedb\.org/)).to have_been_made.times(ResilientTMDBClient::MAX_RETRIES)
    end

    it "does not retry a 404, which is a definitive answer" do
      allow(client).to receive(:sleep)
      stub_request(:get, /api\.themoviedb\.org/).to_return(status: 404, body: "Not Found")

      expect { client.request("person/999999999") }.to raise_error(TMDBNotFoundError)

      expect(client).not_to have_received(:sleep)
      expect(a_request(:get, /api\.themoviedb\.org/)).to have_been_made.once
    end

    it "does not retry a timeout, which already held the request for the full timeout" do
      stub_request(:get, /api\.themoviedb\.org/).to_timeout

      expect { client.request("search/person") }.to raise_error(TMDBTimeoutError)

      expect(a_request(:get, /api\.themoviedb\.org/)).to have_been_made.once
      expect(client.circuit_breaker_status[:failure_count]).to eq(1)
    end

    it "treats any 5xx status as a transient service error" do
      stub_request(:get, /api\.themoviedb\.org/).to_return(status: 501)

      expect { client.request("search/person") }.to raise_error(TMDBServiceError)

      expect(a_request(:get, /api\.themoviedb\.org/)).to have_been_made.times(ResilientTMDBClient::MAX_RETRIES)
      expect(client.circuit_breaker_status[:failure_count]).to eq(1)
    end

    it "does not retry an authentication failure" do
      stub_request(:get, /api\.themoviedb\.org/).to_return(status: 401, body: "Unauthorized")

      expect { client.request("search/person") }.to raise_error(TMDBAuthError)

      expect(a_request(:get, /api\.themoviedb\.org/)).to have_been_made.once
    end
  end

  describe "logging integration" do
    it "logs API requests with circuit breaker context", vcr: { cassette_name: "resilient_client_logging_request" } do
      expect(StructuredLogger).to receive(:debug).with(
        "TMDB API Request",
        hash_including(
          type: "api_request",
          endpoint: "search/person",
          circuit_state: "closed"
        )
      )

      # Use real TMDB API key for VCR recording
      real_client = described_class.new(api_key: ENV.fetch("TMDB_API_KEY", nil))
      real_client.instance_variable_set(:@test_mode, false)
      real_client.instance_variable_get(:@circuit_breaker).reset!

      real_client.request("search/person", { query: "test" })
    end

    it "logs errors with proper context" do
      stub_request(:get, /api\.themoviedb\.org/)
        .to_timeout

      expect(StructuredLogger).to receive(:error).with(
        "TMDB API Error",
        hash_including(
          type: "api_error",
          endpoint: "test"
        )
      ).at_least(:once)

      expect { client.request("test") }.to raise_error(TMDBError)
    end
  end
end
