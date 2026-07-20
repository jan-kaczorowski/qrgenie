# An external OAuth identity (Google / Microsoft / Facebook) linked to a User.
# A single user may link several providers; each (provider, uid) pair is unique.
class Identity < ApplicationRecord
  belongs_to :user

  validates :provider, presence: true
  validates :uid, presence: true, uniqueness: { scope: :provider }
end
