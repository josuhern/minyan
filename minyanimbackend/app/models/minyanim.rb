# One user's attendance answer for one pray (status 1 = will attend, 2 = if needed, 3 = not available).
class Minyanim < ApplicationRecord
  belongs_to :user
  belongs_to :pray
end
