require "test_helper"

class ToursControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create!(email: "tours@example.test", password: "password123")
    post session_path, params: { email: @user.email, password: "password123" }
  end

  test "lists the current user's tours as cards linking to each tour" do
    tour = create_tour("Alps", days: 3)
    other = User.create!(email: "someone@example.test", password: "password123")
    create_tour("Not mine", user: other)

    get tours_path

    assert_response :success
    assert_select "nav.main a[href=?]", tours_path, "Tours"
    assert_select ".tour-grid .activity-card", 1
    assert_select "#tour_#{tour.id}" do
      assert_select "a[href=?]", tour_path(tour), "Alps"
      assert_select ".activity-card-type", "3 days"
      assert_select "dt", "Activities"
      assert_select "dd", "3"
      assert_select "dd", "30 km"
      assert_select "dd", "↑ 300 m"
      assert_select ".activity-card-map img[src=?]", tour_path(tour, format: :png) if StaticMapService.available?
      assert_select ".activity-card-map svg path" unless StaticMapService.available?
    end
  end

  test "shows a tour without activities without a thumbnail" do
    tour = create_tour("Planned", days: 0)

    get tours_path

    assert_select "#tour_#{tour.id}" do
      assert_select "dd", "0"
      assert_select ".activity-card-map img, .activity-card-map svg", 0
    end
  end

  test "shows an empty state" do
    get tours_path

    assert_response :success
    assert_select ".empty-state a[href=?]", new_tour_path
    assert_select ".tour-grid", 0
  end

  test "runs the same number of queries for one tour as for many" do
    create_tour("One")
    get tours_path # warm up schema and session queries
    one = count_queries { get tours_path }

    3.times { |i| create_tour("More #{i}") }
    many = count_queries { get tours_path }

    assert_equal one, many
  end

  test "deleting a tour keeps its activities" do
    tour = create_tour("Alps", days: 2)

    assert_difference -> { Tour.count } => -1, -> { TourMembership.count } => -2, -> { Activity.where(type: nil).count } => 0 do
      delete tour_path(tour)
    end
  end

  test "requires sign in" do
    delete session_path

    get tours_path

    assert_redirected_to new_session_path
  end

  private

  def create_tour(name, user: @user, days: 1)
    tour = Tour.create!(name: name, user: user, activity_type: "Tour")
    days.times do |day|
      start = Time.utc(2026, 6, 1 + day, 9)
      activity = user.activities.create!(name: "#{name} #{day + 1}", start_time: start, end_time: start + 2.hours,
                                         distance: 10_000, elevation_gain: 100, moving_time: 3600)
      activity.segments.create!(segment_index: 0, geom: line(day))
      tour.tour_memberships.create!(activity: activity)
    end
    tour.recalculate_stats!
    tour
  end

  def line(offset)
    Geo.line_string([ Geo.point(13.0 + offset * 0.1, 52.0, 30), Geo.point(13.1 + offset * 0.1, 52.1, 40) ])
  end

  def count_queries
    count = 0
    counter = ->(*, payload) { count += 1 unless payload[:name].in?([ "SCHEMA", "TRANSACTION" ]) }
    ActiveSupport::Notifications.subscribed(counter, "sql.active_record") { yield }
    count
  end
end
