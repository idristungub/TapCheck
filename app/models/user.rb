class User < ApplicationRecord
  has_secure_password

  normalizes :name, with: ->(name) { name.strip.downcase }
  validates :name, presence: true, uniqueness: true
  validates :password, length: { minimum: 8 }, allow_nil: true
end
