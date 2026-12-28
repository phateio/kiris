require 'test_helper'
require 'minitest/mock'
require 'yp_directory'

# YPDirectory#touch is not the Active Record method this cop looks for.
# rubocop:disable Rails/SkipsModelValidations
class YPDirectoryTest < ActiveSupport::TestCase
  # Mirrors HTTParty::Response#nil?, which is true for any response with an empty body.
  Response = Struct.new(:headers) do
    def nil?
      true
    end
  end

  setup do
    @directory = YPDirectory.new('http://yp.example.com/cgi-bin/yp-cgi')
    @directory.reset
  end

  teardown do
    @directory.reset
  end

  test 'add stores the sid from the directory' do
    connect
    assert_equal 'abc', @directory.sid
  end

  test 'add stays disconnected when the directory times out' do
    HTTParty.stub(:post, ->(*) { raise Net::ReadTimeout }) { @directory.add }
    assert_not @directory.connected?
  end

  test 'touch keeps the sid when the directory times out' do
    connect
    HTTParty.stub(:post, ->(*) { raise Net::ReadTimeout }) { @directory.touch }
    assert @directory.connected?
  end

  test 'touch keeps the sid when the response has no YPMessage header' do
    connect
    HTTParty.stub(:post, Response.new({})) { @directory.touch }
    assert @directory.connected?
  end

  test 'touch drops a sid the directory no longer knows' do
    connect
    HTTParty.stub(:post, Response.new('YPMessage' => 'SID does not exist')) { @directory.touch }
    assert_not @directory.connected?
  end

  test 'touch sends nothing without a sid' do
    HTTParty.stub(:post, ->(*) { flunk 'unexpected request' }) { @directory.touch }
  end

  private

  def connect
    HTTParty.stub(:post, Response.new('SID' => 'abc')) { @directory.add }
  end
end
# rubocop:enable Rails/SkipsModelValidations
