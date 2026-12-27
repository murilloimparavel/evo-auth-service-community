require 'rails_helper'

RSpec.describe 'Local session lifecycle', type: :request do
  it 'logs in, resolves the owner, logs out and rejects the revoked bearer' do
    secret = SecureRandom.hex(18) + 'Xy9!'
    user = User.create!(name: 'QA', email: "qa-#{SecureRandom.hex(6)}@example.test", password: secret,
                        password_confirmation: secret, confirmed_at: Time.current)
    headers = { 'Host' => 'localhost' }
    post '/api/v1/auth/login', params: { email: user.email, password: secret }, headers: headers, as: :json
    expect(response.status).to eq(200)
    bearer = response.parsed_body.dig('data', 'token', 'access_token')
    expect(bearer.present?).to be(true)
    authenticated = headers.merge('Authorization' => "Bearer #{bearer}")
    post '/api/v1/auth/validate', headers: authenticated, as: :json
    expect(response.status).to eq(200)
    expect(response.parsed_body.dig('data', 'user', 'id')).to eq(user.id)
    post '/api/v1/auth/logout', headers: authenticated, as: :json
    expect(response.status).to eq(200)
    post '/api/v1/auth/validate', headers: authenticated, as: :json
    expect(response.status).to eq(401)
    TokenValidationService.invalidate_cache_for_token(bearer)
    post '/api/v1/auth/validate', headers: authenticated, as: :json
    expect(response.status).to eq(401)
  end
end
