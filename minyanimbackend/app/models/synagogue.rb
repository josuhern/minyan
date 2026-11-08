class Synagogue < ApplicationRecord
  has_many :users, dependent: :destroy
  has_many :prays, dependent: :destroy
end
