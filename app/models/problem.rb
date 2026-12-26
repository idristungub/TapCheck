# Opened by an unsafe reading. It takes a repair and then a safe reading to close it.
class Problem < ApplicationRecord
  belongs_to :outlet, touch: true
  belongs_to :reading
  belongs_to :repaired_by, class_name: "User", optional: true

  scope :unresolved, -> { where(closed_at: nil) }

  class AlreadyRepaired < StandardError; end

  def repaired? = repaired_at.present?

  def repair!(note:, user:)
    with_lock do
      raise AlreadyRepaired if repaired? || closed_at
      update!(repair_note: note, repaired_by: user, repaired_at: Time.current)
    end
  end

  # A safe reading before any repair isn't enough, because temperatures go up and down.
  def passed!(reading)
    update!(closed_at: Time.current) if repaired? && reading.taken_at >= repaired_at
  end

  # The repair didn't work, so it needs another one. The note stays, to show what was tried.
  def failed_again!(reading)
    update!(repaired_at: nil, repaired_by: nil) if repaired? && reading.taken_at >= repaired_at
  end

  validates :repair_note, presence: true, if: :repaired?
  validates :repair_note, length: { maximum: 500 }
end
