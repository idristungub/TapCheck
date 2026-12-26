# On a real server, this adds one user: set USER_NAME and USER_PASSWORD first.
if ENV["USER_NAME"].present?
  User.find_or_create_by!(name: ENV["USER_NAME"]) { |user| user.password = ENV.fetch("USER_PASSWORD") }
end

# Invented data for trying the app out.
if Rails.env.development? && Site.none?
  sam = User.create!(name: "sam", password: "demo-sam")
  User.create!(name: "priya", password: "demo-priya")

  buildings = {
    [ "Meadow View Care Home", "B1 1BB", "Birmingham" ] => [ [ "Kitchen sink", "hot", 56.2, 3 ], [ "Room 4 basin", "hot", 41.5, 2 ], [ "Room 4 cold tap", "cold", 14.8, 2 ], [ "Staff shower", "hot", 52.0, 40 ] ],
    [ "Northfield Primary School", "B31 2AA", "Birmingham" ] => [ [ "Hall kitchen", "hot", 58.1, 5 ], [ "Year 1 cold tap", "cold", 23.4, 5 ] ],
    [ "Canal House Offices", "B3 1JJ", "Birmingham" ] => [ [ "Second floor kitchen", "hot", 55.3, 8 ], [ "Second floor cold tap", "cold", 16.2, 8 ] ]
  }
  buildings.each do |(name, postcode, area), outlets|
    site = Site.create!(name:, postcode:, area:)
    outlets.each_with_index do |(outlet_name, water, celsius, days_ago), index|
      outlet = site.outlets.create!(name: outlet_name, water:, sensor_code: ("SENSOR-#{site.id}#{index + 1}" if index < 2))
      outlet.record!(celsius: water == "hot" ? 55.5 : 15.5, taken_at: (days_ago + 30).days.ago, user: sam)
      outlet.record!(celsius:, taken_at: days_ago.days.ago, user: sam)
    end
  end
end
