require "application_system_test_case"

class ChecksTest < ApplicationSystemTestCase
  test "someone checks a tap, reports a problem and sees it repaired" do
    tap = hot_tap
    log_in
    visit site_path(site)

    within "#outlet_#{tap.id}" do
      fill_in "Hot water, °C", with: "41"
      assert_text "Too cool"
      fill_in "Hot water, °C", with: "55"
      assert_text "Safe."
      fill_in "Hot water, °C", with: "41"
      click_button "Save"
      assert_text "Needs repair"
      assert_field "Hot water, °C", with: ""
    end
    assert_text "1 of 1 checked this month, 1 problem"

    click_link "Problems"
    fill_in "What did you do?", with: "Adjusted the valve"
    click_button "Repaired"
    assert_text "Repaired, needs a new check (1)"

    visit site_path(site)
    fill_in "Hot water, °C", with: "58"
    click_button "Save"
    assert_text "1 of 1 checked this month, 0 problems"
  end

  test "a sensor reading appears without reloading, and leaves typing and timers alone" do
    kitchen, cold = hot_tap, cold_tap
    shower = site.outlets.create!(name: "Shower", water: "cold")
    log_in
    visit site_path(site)
    assert_selector "turbo-cable-stream-source[connected]", visible: :all
    within("#outlet_#{cold.id}") { fill_in "Cold water, °C", with: "12" }
    within("#outlet_#{shower.id}") { click_button "Run tap 2 min" }

    kitchen.record!(celsius: 43.5)

    within("#outlet_#{kitchen.id}") { assert_text "43.5°C" }
    assert_text "1 of 3 checked this month, 1 problem"
    within("#outlet_#{cold.id}") { assert_field "Cold water, °C", with: "12" }
    within("#outlet_#{shower.id}") { assert_selector "button", text: /\A[12]:\d\d\z/ }
  end

  test "past checks open inside the row and stay open during a live update" do
    tap = hot_tap
    tap.record!(celsius: 57, taken_at: 1.day.ago, user:)
    log_in
    visit site_path(site)
    assert_selector "turbo-cable-stream-source[connected]", visible: :all
    click_link "Past checks"
    assert_selector "tbody tr", count: 1

    tap.record!(celsius: 58)
    assert_selector "tbody tr", count: 2
    assert_text "Sensor"
  end

  test "a wrong temperature shows a message in the row" do
    tap = hot_tap
    log_in
    visit site_path(site)
    page.execute_script("document.querySelector('form[action*=readings]').noValidate = true")
    fill_in "Hot water, °C", with: "500"
    click_button "Save"
    assert_text "Enter a temperature from 0 to 100."
    assert_empty tap.readings
  end
end
