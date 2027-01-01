class TourMembership < ApplicationRecord
  belongs_to :tour
  belongs_to :activity

  # Deleting an activity destroys its memberships, so its tours need new totals.
  # Removing from a tour uses delete_all, which skips this; those callers recalculate.
  after_destroy { tour.recalculate_stats! }
end
