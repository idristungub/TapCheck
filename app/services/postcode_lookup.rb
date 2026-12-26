require "net/http"

# Finds the council area for a postcode, using the free website postcodes.io.
class PostcodeLookup
  class NotFound < StandardError; end

  # Returns nil if the website can't be reached. The area is only for information, so work carries on without it.
  def self.area(postcode)
    uri = URI("https://api.postcodes.io/postcodes/#{ERB::Util.url_encode(postcode)}")
    response = Net::HTTP.start(uri.host, uri.port, use_ssl: true, open_timeout: 2, read_timeout: 3) { |http| http.get(uri) }

    raise NotFound if response.is_a?(Net::HTTPNotFound)
    return unless response.is_a?(Net::HTTPSuccess)
    JSON.parse(response.body).dig("result", "admin_district")
  rescue SocketError, SystemCallError, Timeout::Error, OpenSSL::SSL::SSLError, IOError, JSON::ParserError => error
    Rails.logger.warn "Postcode lookup failed: #{error.class}"
    nil
  end
end
