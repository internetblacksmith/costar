# frozen_string_literal: true

require "spec_helper"

RSpec.describe "Removed prototype routes", type: :request do
  def app
    CoStarApp
  end

  %w[/templates /1 /5 /prototypes/index.html].each do |path|
    it "no longer serves #{path}" do
      get path

      expect(last_response.status).to eq(404)
    end
  end
end
