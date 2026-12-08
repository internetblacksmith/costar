# frozen_string_literal: true

require "spec_helper"

RSpec.describe "Output escaping", type: :request do
  def app
    CoStarApp
  end

  let(:tmdb_service) { CoStarApp.settings.tmdb_service }

  def profile(name)
    double("ActorDTO", name: name)
  end

  describe "share links (GET /)" do
    it "keeps apostrophes in actor names intact" do
      allow(tmdb_service).to receive(:get_actor_profile).and_return(profile("Lupita Nyong'o"))

      get "/", actor1_id: "1267329", actor2_id: "31"

      expect(last_response.body).to include(%(selectActor("1267329", "Lupita Nyong'o", 'actor1')))
    end

    it "cannot be broken out of with a crafted actor name" do
      allow(tmdb_service).to receive(:get_actor_profile).and_return(profile(%("</script><script>alert(1)</script>)))

      get "/", actor1_id: "1", actor2_id: "2"

      expect(last_response.body).not_to include("<script>alert(1)")
      expect(last_response.body).to include('\\u003c/script\\u003e')
    end

    it "does not reflect a crafted actor ID into the inline script" do
      allow(tmdb_service).to receive(:get_actor_profile).and_return(nil)

      get "/", actor1_id: "';alert(1);//</script>", actor2_id: "2"

      expect(last_response.body).not_to include("';alert(1);//</script>")
      expect(last_response.body).to include(%q(value = "';alert(1);//\\u003c/script\\u003e";))
    end
  end

  describe "search suggestions" do
    let(:hostile_name) { %(Bobby <img src=x onerror=alert(1)> O'Tables) }

    before do
      actor = double("ActorDTO", to_h: { id: 7, name: hostile_name, known_for: [] })
      results = double("SearchResultsDTO", actors: [actor])
      allow(tmdb_service).to receive(:search_actors).and_return(results)
    end

    it "escapes TMDB text in markup and in the onclick handler" do
      get "/api/actors/search", q: "bobby", field: "actor1"

      expect(last_response.status).to eq(200)
      expect(last_response.body).not_to include("<img src=x")
      expect(last_response.body).to include("<strong>Bobby &lt;img src=x onerror=alert(1)&gt; O&#39;Tables</strong>")
      expect(last_response.body).to include("selectActor(&quot;7&quot;, &quot;Bobby \\u003cimg src=x onerror=alert(1)\\u003e O&#39;Tables&quot;, &quot;actor1&quot;)")
    end
  end

  describe "error fragments" do
    let(:renderer) { Class.new { include ApiRenderer }.new }

    it "escapes search and comparison error messages" do
      expect(renderer.render_search_error("<b>boom</b>")).to include("&lt;b&gt;boom&lt;/b&gt;")
      expect(renderer.render_comparison_error("<b>boom</b>")).to include("&lt;b&gt;boom&lt;/b&gt;")
    end

    it "escapes validation errors" do
      expect(renderer.render_validation_errors(["<i>bad</i>"])).to include("&lt;i&gt;bad&lt;/i&gt;")
    end
  end
end
