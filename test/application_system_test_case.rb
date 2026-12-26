require "test_helper"

# Between tests, Capybara 3.40 sends a "clear everything" command that newer versions of Chrome refuse.
# This app only stores cookies, so clear those instead. Remove this when Capybara is fixed.
module ClearOnlyCookies
  def execute_cdp(command, params = {})
    command == "Storage.clearDataForOrigin" ? super("Network.clearBrowserCookies") : super
  end
end
Capybara::Selenium::Driver::ChromeDriver.prepend(ClearOnlyCookies)

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :selenium, using: :headless_chrome, screen_size: [ 390, 844 ] # The size of a phone.

  # Live updates are sent by background jobs, so run them as the real app does.
  setup { ActiveJob::Base.queue_adapter = :async }

  def log_in
    visit login_path
    fill_in "Name", with: user.name
    fill_in "Password", with: PASSWORD
    click_button "Log in"
    assert_text "Buildings"
  end
end
