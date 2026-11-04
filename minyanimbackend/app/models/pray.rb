class Pray < ApplicationRecord
    belongs_to :synagogue
    has_many :minyanims, dependent: :destroy
end
