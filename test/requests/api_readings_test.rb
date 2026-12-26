require "test_helper"

class ApiReadingsTest < ActionDispatch::IntegrationTest
  setup { @tap = hot_tap(sensor_code: "SENSOR-1") }

  def send_readings(readings, token: "local-api-token")
    post "/api/readings", params: { readings: }, as: :json, headers: { "Authorization" => "Bearer #{token}" }
  end

  def reading(**changes) = { id: "r-1", sensor: "SENSOR-1", celsius: 43.5, taken_at: 1.minute.ago.iso8601 }.merge(changes)
  def statuses = response.parsed_body["results"].map { it["status"] }

  test "saves a reading and opens a problem when it is unsafe" do
    send_readings [ reading ]
    assert_equal [ "saved" ], statuses
    assert_equal 43.5, @tap.reload.last_celsius
    assert_equal 1, @tap.problems.count
  end

  test "a reading sent twice is saved once" do
    2.times { send_readings [ reading ] }
    assert_equal [ "duplicate" ], statuses
    send_readings [ reading(id: "r-2"), reading(id: "r-2") ]
    assert_equal %w[saved duplicate], statuses
    assert_equal 2, Reading.count
  end

  test "a bad reading doesn't stop the good ones" do
    send_readings [ reading(id: "a", sensor: "UNKNOWN"), reading(id: "b", celsius: 500), reading(id: "c", taken_at: "yesterday"),
                    reading(id: ""), reading(id: "e", sensor: nil), reading(id: "f") ]
    assert_equal %w[rejected rejected rejected rejected rejected saved], statuses
    assert_equal "No outlet has that sensor.", response.parsed_body["results"].first["reason"]
  end

  test "needs the right token" do
    [ "wrong", "" ].each do |token|
      send_readings [ reading ], token: token
      assert_response :unauthorized
    end
    assert_equal 0, Reading.count
  end

  test "refuses requests in the wrong shape" do
    [ nil, [], "text", [ 1 ], [ reading ] * 101 ].each do |readings|
      send_readings readings
      assert_response :bad_request
    end
  end
end
