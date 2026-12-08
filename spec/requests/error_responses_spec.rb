# frozen_string_literal: true

require "spec_helper"

RSpec.describe "Error responses", type: :request do
  def app
    CoStarApp
  end

  let(:tmdb_service) { CoStarApp.settings.tmdb_service }

  describe "messages shown to clients" do
    let(:internal_detail) { "Failed to open TCP connection to api.themoviedb.org:443 (getaddrinfo)" }

    before do
      allow(tmdb_service).to receive(:search_actors).and_raise(TMDBServiceError, "Network error: #{internal_detail}")
      allow(tmdb_service).to receive(:get_actor_movies).and_raise(TMDBAuthError, "API key invalid or expired")
    end

    it "does not include upstream or internal detail in HTML fragments" do
      get "/api/actors/search", q: "tom", field: "actor1"

      expect(last_response.body).to include("Movie data is temporarily unavailable")
      expect(last_response.body).not_to include("getaddrinfo")
    end

    it "answers JSON endpoints with a 5xx and a generic message, not TMDB's status" do
      get "/api/actors/31/movies"

      expect(last_response.status).to eq(503)
      expect(last_response.body).not_to include("API key")
    end
  end

  describe "share links with malformed input" do
    before { allow(tmdb_service).to receive(:get_actor_profile).and_return(nil) }

    it "renders the page when an ID is not valid UTF-8" do
      get "/?actor1_id=%ff%fe&actor2_id=1"

      expect(last_response.status).to eq(200)
    end
  end

  describe "unhandled errors" do
    around do |example|
      settings = { raise_errors: app.raise_errors, show_exceptions: app.show_exceptions }
      app.set :raise_errors, false
      app.set :show_exceptions, false
      example.run
    ensure
      app.set settings
    end

    it "serves the 500 page with a 500 status" do
      allow(tmdb_service).to receive(:get_actor_profile).and_return(nil)
      allow_any_instance_of(app).to receive(:erb).and_raise(StandardError, "boom")

      get "/"

      expect(last_response.status).to eq(500)
      expect(last_response.body).to include("<html")
      expect(last_response.body).not_to include("boom")
    end

    it "answers JSON clients with a JSON 500" do
      allow_any_instance_of(app).to receive(:erb).and_raise(StandardError, "boom")

      get "/", {}, { "HTTP_X_REQUESTED_WITH" => "XMLHttpRequest" }

      expect(last_response.status).to eq(500)
      expect(last_response.body).not_to include("boom")
    end
  end
end
