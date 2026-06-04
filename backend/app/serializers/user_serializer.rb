class UserSerializer
  include JSONAPI::Serializer
  set_type :user
  attributes :email, :name, :plan, :created_at
end
