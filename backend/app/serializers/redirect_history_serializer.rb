class RedirectHistorySerializer
  include JSONAPI::Serializer
  set_type :redirect_history
  attributes :from_value, :to_value, :created_at
end
