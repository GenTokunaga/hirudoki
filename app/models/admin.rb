class Admin < ApplicationRecord
  devise :database_authenticatable, :rememberable, :validatable

  validates :name, presence: true, length: { maximum: 50 }
end
