require "test_helper"

class PostcodeLookupTest < ActiveSupport::TestCase
  ADDRESS = "https://api.postcodes.io/postcodes/B1%201BB"

  test "finds the council area" do
    stub_request(:get, ADDRESS).to_return(body: { result: { admin_district: "Birmingham" } }.to_json)
    assert_equal "Birmingham", PostcodeLookup.area("B1 1BB")
  end

  test "says when the postcode doesn't exist" do
    stub_request(:get, ADDRESS).to_return(status: 404)
    assert_raises(PostcodeLookup::NotFound) { PostcodeLookup.area("B1 1BB") }
  end

  test "gives nothing when the website is slow, broken or talking nonsense" do
    stub_request(:get, ADDRESS).to_timeout
    assert_nil PostcodeLookup.area("B1 1BB")
    stub_request(:get, ADDRESS).to_return(status: 500)
    assert_nil PostcodeLookup.area("B1 1BB")
    stub_request(:get, ADDRESS).to_return(body: "<html>")
    assert_nil PostcodeLookup.area("B1 1BB")
  end
end
