# frozen_string_literal: true

require "spec_helper"

RSpec.describe "movie comparison view" do
  def actor(id, name)
    { id: id, name: name, profile_path: nil }
  end

  def render(shared_actors:, processed_actors:)
    app = CoStarApp.new!
    { :@movie1 => { id: 1, title: "Heat", poster_path: nil, year: 1995 },
      :@movie2 => { id: 2, title: "Alien", poster_path: nil, year: 1979 },
      :@shared_actors => shared_actors,
      :@processed_actors => processed_actors }.each { |name, value| app.instance_variable_set(name, value) }
    Capybara.string(app.erb(:movie_comparison, layout: false))
  end

  let(:individual_rows) do
    [
      { type: :paired,
        left: { actor: actor(10, "Al Pacino"), character: "Vincent Hanna" },
        right: { actor: actor(20, "Sigourney Weaver"), character: "Ripley" } },
      { type: :single, actor_entry: { actor: actor(11, "Val Kilmer"), character: "Chris Shiherlis", side: :left } }
    ]
  end

  context "when the movies share no actors" do
    subject(:page) { render(shared_actors: [], processed_actors: individual_rows) }

    it "says so and reports a count of zero" do
      expect(page).to have_css(".mc-no-results", text: "don't share any actors")
      expect(page).to have_css(".connection-orb__sphere", text: "0")
    end

    it "still renders both casts, hidden until the All switch shows them" do
      rows = page.all(".mc-actor-row.mc-individual-actor", visible: :all)

      expect(rows.map { |row| row.find(".mc-actor-name", visible: :all).text(:all) })
        .to eq(["Al Pacino", "Sigourney Weaver", "Val Kilmer"])
      expect(rows.map { |row| row[:style] }).to all(include("display: none"))
    end
  end

  context "when the movies share an actor" do
    subject(:page) do
      shared = { type: :shared, actors: [
        { side: :left, actor: actor(30, "Tom Noonan"), character: "Kelso" },
        { side: :right, actor: actor(30, "Tom Noonan"), character: "Guard" }
      ] }
      render(shared_actors: [shared], processed_actors: [shared] + individual_rows)
    end

    it "shows the shared row straight away, with a role under each movie" do
      expect(page).to have_css(".mc-shared-actor-row .mc-actor-name", text: "Tom Noonan")
      expect(page).to have_css(".mc-shared-actor-row .mc-col-movie1", text: "Kelso")
      expect(page).to have_css(".mc-shared-actor-row .mc-col-movie2", text: "Guard")
      expect(page).to have_no_css(".mc-no-results")
    end
  end
end
