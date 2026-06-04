class ApplicationController < ActionController::API
  before_action :authenticate_user!

  def current_host
    request.host_with_port
  end

  def serializer_params
    { host: current_host }
  end

  # Returns a FLAT resource hash: { id, ...attributes } with no JSON:API
  # type/attributes/relationships envelope (the frontend reads attrs top-level).
  def flatten_resource(serializer, obj, **opts)
    data = serializer.new(obj, params: serializer_params, **opts).serializable_hash[:data]
    { id: obj.id }.merge(data[:attributes])
  end

  def render_success(data, status: :ok)
    render json: data, status: status
  end

  def render_error(errors, status: :unprocessable_entity)
    render json: { errors: Array(errors) }, status: status
  end
end
