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
end
