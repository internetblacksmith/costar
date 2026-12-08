# frozen_string_literal: true

require "spec_helper"
require "digest"

RSpec.describe "Asset versioning", type: :request do
  def app
    CoStarApp
  end

  def asset_urls
    get "/"
    last_response.body.scan(%r{(?:src|href)="(/(?:js|css)/[^"]+)"}).flatten
  end

  it "versions every local script and stylesheet by its content" do
    urls = asset_urls

    expect(urls).not_to be_empty
    urls.each do |url|
      path, version = url.split("?v=")
      expected = Digest::SHA256.file(File.join("public", path)).hexdigest[0, 12]

      expect(version).to eq(expected), "#{path} has version #{version.inspect}"
    end
  end

  it "gives the same URLs on every request so browsers can cache them" do
    first = asset_urls
    allow(Time).to receive(:now).and_return(Time.now + 3600)

    expect(asset_urls).to eq(first)
  end

  it "leaves the path unversioned when the file does not exist" do
    expect(CoStarApp.asset_version("/js/missing.js")).to be_nil
  end
end
