class User < ApplicationRecord
	belongs_to :user_type
	belongs_to :synagogue
	has_many :minyanims, dependent: :destroy
	has_secure_password
end
