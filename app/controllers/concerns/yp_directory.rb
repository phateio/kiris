require 'zlib'
require 'httparty'

class YPDirectory
  attr_reader :yp_url
  attr_reader :yp_sid_key
  attr_reader :sid

  def initialize(yp_url)
    yp_unique = Zlib.crc32(yp_url).to_s(16).rjust(8, '0')
    @yp_url = yp_url
    @yp_sid_key = "yp_#{yp_unique}_sid".to_sym
    @sid ||= Rails.cache.read(@yp_sid_key)
  end

  def add(params = {})
    params[:action] = 'add'
    response = post(params)
    return unless response
    @sid = response.headers['SID']
    Rails.cache.write(@yp_sid_key, @sid)
  end

  def touch(params = {})
    return unless connected?
    params[:action] = 'touch'
    params[:sid] = @sid
    response = post(params)
    return unless response
    reset if response.headers['YPMessage'].to_s.include?('SID does not exist')
  end

  def remove(params = {})
    params[:action] = 'remove'
    params[:sid] = @sid
    post(params)
    reset
  end

  def reset
    Rails.cache.delete(@yp_sid_key)
    @sid = nil
  end

  def connected?
    @sid.to_s.present?
  end

  private

  # A directory listing is best effort: an unreachable directory must not raise into the caller.
  def post(params)
    HTTParty.post(@yp_url, query: params)
  rescue StandardError => e
    Rails.logger.warn("YPDirectory #{params[:action]} failed: #{e.class}: #{e.message}")
    nil
  end
end
