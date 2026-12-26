require "test_helper"

class OutletTest < ActiveSupport::TestCase
  test "the limits are 50 and over for hot, under 20 for cold" do
    assert hot_tap.safe?(50)
    assert_not site.outlets.first.safe?(49.9)
    assert cold_tap.safe?(19.9)
    assert_not site.outlets.last.safe?(20)
  end

  test "a check is due after a month" do
    never, recent, old = hot_tap, cold_tap, site.outlets.create!(name: "Shower", water: "hot")
    recent.record!(celsius: 12, taken_at: 27.days.ago)
    old.record!(celsius: 60, taken_at: 32.days.ago)

    assert_equal [ never, old ], Outlet.due.order(:id)
    assert_equal [ true, false, true ], [ never, recent, old ].map { it.reload.due? }
  end

  test "an unsafe reading opens one problem, however many times it happens" do
    tap = hot_tap
    3.times { tap.record!(celsius: 40) }
    assert_equal 1, tap.problems.count
  end

  test "a safe reading before the repair doesn't close the problem" do
    tap = hot_tap
    tap.record!(celsius: 40)
    tap.record!(celsius: 60)
    assert_nil tap.problems.sole.closed_at
  end

  test "a safe reading after the repair closes the problem" do
    tap = hot_tap
    tap.record!(celsius: 40)
    tap.problems.sole.repair!(note: "New valve", user:)
    travel(1.minute) { tap.record!(celsius: 60) }
    assert_not_nil tap.problems.sole.closed_at
  end

  test "an unsafe reading after the repair asks for another repair and keeps the note" do
    tap = hot_tap
    tap.record!(celsius: 40)
    tap.problems.sole.repair!(note: "New valve", user:)
    travel(1.minute) { tap.record!(celsius: 45) }
    problem = tap.problems.sole
    assert_not problem.repaired?
    assert_equal "New valve", problem.repair_note
  end

  test "a reading taken before the repair but received after it changes nothing" do
    tap = hot_tap
    tap.record!(celsius: 40, taken_at: 3.hours.ago)
    tap.problems.sole.repair!(note: "New valve", user:)
    tap.record!(celsius: 60, taken_at: 1.hour.ago)
    assert_nil tap.problems.sole.closed_at
    assert tap.problems.sole.repaired?
  end

  test "an old reading that arrives late is kept but doesn't replace a newer one" do
    tap = hot_tap
    tap.record!(celsius: 60, taken_at: 1.hour.ago)
    tap.record!(celsius: 40, taken_at: 2.hours.ago)
    assert_equal 60, tap.last_celsius
    assert_equal 2, tap.readings.count
    assert_empty tap.problems
  end

  test "impossible readings are refused" do
    tap = hot_tap
    [ nil, "warm", -1, 101 ].each { |celsius| assert_raises(ActiveRecord::RecordInvalid) { tap.record!(celsius:) } }
    assert_raises(ActiveRecord::RecordInvalid) { tap.record!(celsius: 60, taken_at: 1.hour.from_now) }
    assert_nil tap.reload.last_checked_at
  end

  test "the database itself allows only one open problem for an outlet" do
    tap = hot_tap
    tap.record!(celsius: 40)
    assert_raises(ActiveRecord::RecordNotUnique) { Problem.create!(outlet: tap, reading: tap.readings.first) }
  end
end
