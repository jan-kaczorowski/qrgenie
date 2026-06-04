module AuthHelpers
  # Returns a hash with the Authorization header set to a valid JWT for the given user.
  def auth_headers(user)
    # Use devise-jwt TestHelpers
    Devise::JWT::TestHelpers.auth_headers({}, user)
  end

  # Makes an authed request using the given user.
  def authed_get(path, user:, **options)
    get path, headers: auth_headers(user), **options
  end

  def authed_post(path, user:, **options)
    post path, headers: auth_headers(user).merge("Content-Type" => "application/json"), **options
  end

  def authed_patch(path, user:, **options)
    patch path, headers: auth_headers(user).merge("Content-Type" => "application/json"), **options
  end

  def authed_delete(path, user:, **options)
    delete path, headers: auth_headers(user), **options
  end
end
