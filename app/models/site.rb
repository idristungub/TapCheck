# A building we look after.
class Site < ApplicationRecord
  has_many :outlets, dependent: :restrict_with_error

  normalizes :name, with: ->(name) { name.squish }
  normalizes :postcode, with: ->(postcode) { postcode.squish.upcase }
  validates :name, presence: true, uniqueness: { case_sensitive: false }, length: { maximum: 100 }
  validates :postcode, presence: true, length: { maximum: 8 }

  # Tells every open page showing this building, or the list of buildings, to update itself.
  after_commit do
    broadcast_refresh_later_to self
    broadcast_refresh_later_to :sites
  end
end
