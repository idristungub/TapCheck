ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"
require "webmock/minitest"

# Tests must never reach the real internet. The browser tests need this computer only.
WebMock.disable_net_connect!(allow_localhost: true)

module ActiveSupport
  class TestCase
    include ActionCable::TestHelper
    PASSWORD = "test-password"

    def user = @user ||= User.create!(name: "sam", password: PASSWORD)
    def site = @site ||= Site.create!(name: "Test House", postcode: "B1 1BB")
    def hot_tap(**options) = site.outlets.create!(name: "Kitchen", water: "hot", **options)
    def cold_tap(**options) = site.outlets.create!(name: "Cold tap", water: "cold", **options)
  end
end

class ActionDispatch::IntegrationTest
  def log_in = post(login_path, params: { name: user.name, password: PASSWORD })
end
