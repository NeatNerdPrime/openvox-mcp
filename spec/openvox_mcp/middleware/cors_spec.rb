# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'spec_helper'
require 'rack/test'

RSpec.describe OpenvoxMCP::Middleware::Cors do
  include Rack::Test::Methods

  let(:inner_app) { ->(_env) { [200, { 'content-type' => 'application/json' }, ['ok']] } }
  let(:config) do
    cfg = OpenvoxMCP::CorsConfig.new
    cfg.enabled = true
    cfg.origins = ['http://localhost:3000']
    cfg
  end
  let(:app) { described_class.new(inner_app, config: config) }

  describe 'preflight OPTIONS request' do
    it 'returns 204 with CORS headers' do
      header 'Origin', 'http://localhost:3000'
      header 'Access-Control-Request-Method', 'POST'
      options '/'
      expect(last_response.status).to eq(204)
    end

    it 'includes allowed methods' do
      header 'Origin', 'http://localhost:3000'
      header 'Access-Control-Request-Method', 'POST'
      options '/'
      expect(last_response.headers['access-control-allow-methods']).to include('POST')
    end

    it 'includes allowed headers' do
      header 'Origin', 'http://localhost:3000'
      header 'Access-Control-Request-Method', 'POST'
      options '/'
      expect(last_response.headers['access-control-allow-headers']).to include('Authorization')
    end

    it 'includes max-age' do
      header 'Origin', 'http://localhost:3000'
      header 'Access-Control-Request-Method', 'POST'
      options '/'
      expect(last_response.headers['access-control-max-age']).to eq('86400')
    end
  end

  describe 'regular request with Origin' do
    it 'adds CORS origin header for allowed origin' do
      header 'Origin', 'http://localhost:3000'
      get '/'
      expect(last_response.headers['access-control-allow-origin']).to eq('http://localhost:3000')
    end

    it 'returns empty origin for disallowed origin' do
      header 'Origin', 'http://evil.example.com'
      get '/'
      expect(last_response.headers['access-control-allow-origin']).to eq('')
    end
  end

  describe 'request without Origin' do
    it 'does not add CORS headers' do
      get '/'
      expect(last_response.headers).not_to have_key('access-control-allow-origin')
    end
  end
end
