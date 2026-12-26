require "test_helper"

class PagesTest < ActionDispatch::IntegrationTest
  test "every page needs a login" do
    tap = hot_tap
    [ root_path, site_path(site), new_site_path, problems_path, outlet_readings_path(tap) ].each do |path|
      get path
      assert_redirected_to login_path
    end
  end

  test "a wrong password is refused" do
    post login_path, params: { name: user.name, password: "wrong" }
    get root_path
    assert_redirected_to login_path
  end

  test "the list counts problems and checks that are due" do
    hot_tap.record!(celsius: 40)
    cold_tap
    log_in
    get root_path
    assert_select "##{dom_id(site)}", /1 problem.*1 check due/m
  end

  test "adding a building looks up its area" do
    stub_request(:get, "https://api.postcodes.io/postcodes/B1%201BB").to_return(body: { result: { admin_district: "Birmingham" } }.to_json)
    log_in
    post sites_path, params: { site: { name: "New Place", postcode: " b1  1bb " } }
    assert_equal [ "B1 1BB", "Birmingham" ], Site.find_by!(name: "New Place").values_at(:postcode, :area)
  end

  test "a building is added even if the postcode website is down, but not with a wrong postcode" do
    log_in
    stub_request(:get, /postcodes.io/).to_timeout
    post sites_path, params: { site: { name: "Offline Place", postcode: "B1 1BB" } }
    assert Site.exists?(name: "Offline Place")

    stub_request(:get, /postcodes.io/).to_return(status: 404)
    post sites_path, params: { site: { name: "Wrong Place", postcode: "ZZ1 1ZZ" } }
    assert_response :unprocessable_entity
    assert_select "[role=alert]", /Postcode wasn't found/
    assert_not Site.exists?(name: "Wrong Place")
  end

  test "names are shown as text, never run as HTML" do
    hot_tap.update!(name: "<script>alert(1)</script>")
    log_in
    get site_path(site)
    assert_no_match "<script>alert", response.body
  end

  test "two people can't record the same repair" do
    tap = hot_tap
    tap.record!(celsius: 40)
    log_in
    patch problem_path(tap.problems.sole), params: { repair_note: "First" }
    patch problem_path(tap.problems.sole), params: { repair_note: "Second" }
    follow_redirect!
    assert_select "[role=alert]", /already recorded/
    assert_equal "First", tap.problems.sole.repair_note
  end

  test "a repair needs a note" do
    tap = hot_tap
    tap.record!(celsius: 40)
    log_in
    patch problem_path(tap.problems.sole), params: { repair_note: " " }
    assert_not tap.problems.sole.repaired?
  end

  private
    def dom_id(record) = ActionView::RecordIdentifier.dom_id(record)
end
