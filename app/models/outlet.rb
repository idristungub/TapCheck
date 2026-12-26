# A tap or shower whose water temperature is checked every month.
class Outlet < ApplicationRecord
  HOT_MINIMUM = 50
  COLD_MAXIMUM = 20

  belongs_to :site, touch: true
  has_many :readings, dependent: :restrict_with_error
  has_many :problems, dependent: :restrict_with_error
  has_one :open_problem, -> { where(closed_at: nil) }, class_name: "Problem"

  enum :water, { hot: "hot", cold: "cold" }, validate: true
  normalizes :name, with: ->(name) { name.squish }
  normalizes :sensor_code, with: ->(code) { code.strip.presence }
  validates :name, presence: true, length: { maximum: 100 }, uniqueness: { scope: :site_id, case_sensitive: false }
  validates :sensor_code, uniqueness: true, allow_nil: true

  scope :due, -> { where(last_checked_at: nil).or(where(last_checked_at: ..1.month.ago)) }

  def due? = last_checked_at.nil? || last_checked_at <= 1.month.ago

  def safe?(celsius) = hot? ? celsius >= HOT_MINIMUM : celsius < COLD_MAXIMUM

  # How long to run the tap before measuring.
  def seconds_to_run = hot? ? 60 : 120

  # Saves a reading and works out what it means. Everything is saved together or not at all.
  def record!(celsius:, taken_at: Time.current, user: nil, external_id: nil)
    with_lock do
      reading = readings.create!(celsius:, taken_at:, user:, external_id:)
      # A sensor that was offline can send old readings late. They are kept, but don't change today's picture.
      if last_checked_at.nil? || reading.taken_at >= last_checked_at
        update!(last_celsius: reading.celsius, last_checked_at: reading.taken_at)
        update_problem(reading)
      end
      reading
    end
  end

  private
    def update_problem(reading)
      if !safe?(reading.celsius)
        open_problem ? open_problem.failed_again!(reading) : create_open_problem!(reading:)
      else
        open_problem&.passed!(reading)
      end
    end
end
