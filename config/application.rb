require_relative "boot"

require "rails"
# Only the parts of Rails this app uses.
require "active_model/railtie"
require "active_job/railtie"
require "active_record/railtie"
require "action_controller/railtie"
require "action_view/railtie"
require "action_cable/engine"
require "rails/test_unit/railtie"

Bundler.require(*Rails.groups)

module TapCheck
  class Application < Rails::Application
    config.load_defaults 8.1

    # Times are stored in UTC and shown in UK time.
    config.time_zone = "London"
  end
end
