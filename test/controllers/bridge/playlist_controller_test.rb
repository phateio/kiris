require 'test_helper'

class Bridge::PlaylistControllerTest < ActionController::TestCase
  setup do
    @original_secret_key = $BRIDGE_SECRET_KEY
    $BRIDGE_SECRET_KEY = 'test-secret'
    @track = tracks(:one)
  end

  teardown do
    $BRIDGE_SECRET_KEY = @original_secret_key
  end

  test 'should get index' do
    get :index, format: 'json'
    assert_response :success
  end

  test 'update falls back to szhash when id is blank' do
    post :update, format: 'json', secret_key: 'test-secret', id: '', szhash: @track.szhash
    assert_response :success
    assert_equal [@track.id], Playlist.where.not(playedtime: Time.at(0).utc).pluck(:track_id)
  end

  test 'update rejects an unknown track without clearing the current one' do
    playing = Playlist.create!(track_id: @track.id, playedtime: Time.now.utc)
    post :update, format: 'json', secret_key: 'test-secret', id: '', szhash: 'unknown'
    assert_response :unprocessable_entity
    assert Playlist.exists?(playing.id)
  end

  test 'update rejects a wrong secret key' do
    post :update, format: 'json', secret_key: 'wrong', id: @track.id
    assert_response :forbidden
  end
end
