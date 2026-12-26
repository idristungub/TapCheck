class Reading < ApplicationRecord
  belongs_to :outlet
  belongs_to :user, optional: true

  validates :celsius, numericality: { greater_than_or_equal_to: 0, less_than_or_equal_to: 100 }
  validates :taken_at, presence: true
  validate :taken_at_is_not_in_the_future

  scope :newest_first, -> { order(taken_at: :desc, id: :desc) }

  def safe? = outlet.safe?(celsius)

  private
    # A few minutes are allowed because clocks are rarely exactly right.
    def taken_at_is_not_in_the_future
      errors.add(:taken_at, "is in the future") if taken_at&.after?(5.minutes.from_now)
    end
end
