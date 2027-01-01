require "test_helper"

class TourTest < ActiveSupport::TestCase
  # The cached map images are keyed on updated_at.
  test "recalculating stats moves updated_at on" do
    user = User.create!(email: "tour@example.test", password: "password123")
    tour = Tour.create!(name: "Alps", user: user, activity_type: "Tour")
    tour.tour_memberships.create!(activity: user.activities.create!(distance: 10_000))

    travel 1.minute do
      assert_changes -> { tour.reload.updated_at.to_i } do
        tour.recalculate_stats!
      end
    end
  end

  test "destroying an activity takes it out of its tour's stats" do
    user = User.create!(email: "tour@example.test", password: "password123")
    tour = Tour.create!(name: "Alps", user: user, activity_type: "Tour")
    first, last = [ 1, 2 ].map do |day|
      start = Time.utc(2026, 6, day, 9)
      user.activities.create!(start_time: start, end_time: start + 1.hour, distance: 10_000, elevation_gain: 100)
    end
    [ first, last ].each { |activity| tour.tour_memberships.create!(activity: activity) }
    tour.recalculate_stats!

    travel 1.minute do
      assert_changes -> { tour.reload.updated_at.to_i } do
        last.destroy!
      end
    end

    assert_equal 10_000, tour.distance
    assert_equal 100, tour.elevation_gain
    assert_equal first.end_time, tour.end_time
  end
end
