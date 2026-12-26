# Where the gateway sends sensor readings. Each reading gets its own answer, so one bad reading doesn't block the rest.
class Api::ReadingsController < ActionController::API
  include ActionController::HttpAuthentication::Token::ControllerMethods

  LIMIT = 100
  before_action :check_token

  def create
    readings = params[:readings]
    unless readings.is_a?(Array) && readings.size.between?(1, LIMIT) && readings.all?(ActionController::Parameters)
      return render json: { error: "Send 1 to #{LIMIT} readings." }, status: :bad_request
    end
    render json: { results: readings.map { |reading| { id: reading[:id], **save(reading) } } }
  end

  private
    def save(reading)
      id = reading[:id].to_s
      return rejected("The id is missing.") if id.blank?
      return { status: "duplicate" } if Reading.exists?(external_id: id)

      outlet = Outlet.find_by(sensor_code: reading[:sensor].to_s.presence || (return rejected("The sensor is missing.")))
      return rejected("No outlet has that sensor.") unless outlet

      outlet.record!(celsius: reading[:celsius], taken_at: Time.iso8601(reading[:taken_at].to_s), external_id: id)
      { status: "saved" }
    rescue ActiveRecord::RecordNotUnique
      { status: "duplicate" } # The same reading arrived twice at the same moment.
    rescue ActiveRecord::RecordInvalid => error
      rejected(error.record.errors.full_messages.to_sentence)
    rescue ArgumentError
      rejected("The time isn't valid.")
    end

    def rejected(reason) = { status: "rejected", reason: }

    def check_token
      expected = ENV["API_TOKEN"].presence || (Rails.env.local? ? "local-api-token" : nil)
      allowed = expected && authenticate_with_http_token { |token, _| ActiveSupport::SecurityUtils.secure_compare(token, expected) }
      render json: { error: "Wrong or missing token." }, status: :unauthorized unless allowed
    end
end
