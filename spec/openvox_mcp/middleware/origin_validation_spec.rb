# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'spec_helper'
require 'rack/test'

RSpec.describe OpenvoxMCP::Middleware::OriginValidation do
  include Rack::Test::Methods

  let(:inner_app) { ->(_env) { [200, { 'content-type' => 'application/json' }, ['ok']] } }
  let(:config) { OpenvoxMCP::OriginConfig.new }
  let(:app) { described_class.new(inner_app, config: config) }

  before do
    allow(OpenvoxMCP::SecurityLogger).to receive(:origin_rejected)
    config.suppress_default_warning = true
  end

  describe 'with default allowlist' do
    it 'allows localhost origin' do
      header 'Origin', 'http://localhost:3000'
      get '/'
      expect(last_response.status).to eq(200)
    end

    it 'allows 127.0.0.1 origin' do
      header 'Origin', 'http://127.0.0.1:9393'
      get '/'
      expect(last_response.status).to eq(200)
    end

    it 'rejects external origin' do
      header 'Origin', 'http://evil.example.com'
      get '/'
      expect(last_response.status).to eq(403)
    end

    it 'logs rejected origins' do
      expect(OpenvoxMCP::SecurityLogger).to receive(:origin_rejected)
      header 'Origin', 'http://evil.example.com'
      get '/'
    end
  end

  describe 'with absent Origin header' do
    it 'allows request (CLI clients)' do
      get '/'
      expect(last_response.status).to eq(200)
    end
  end

  describe 'with strict_mode enabled' do
    before { config.strict_mode = true }

    it 'rejects absent Origin header' do
      get '/'
      expect(last_response.status).to eq(403)
    end

    it 'includes error message about strict mode' do
      get '/'
      body = JSON.parse(last_response.body)
      expect(body['error']['message']).to include('strict mode')
    end
  end

  describe 'with custom allowlist' do
    before { config.allowed_origins = ['https://myapp.example.com'] }

    it 'allows matching origin' do
      header 'Origin', 'https://myapp.example.com'
      get '/'
      expect(last_response.status).to eq(200)
    end

    it 'rejects non-matching origin' do
      header 'Origin', 'http://localhost:3000'
      get '/'
      expect(last_response.status).to eq(403)
    end
  end

  describe 'wildcard port matching' do
    it 'matches any port for localhost:*' do
      header 'Origin', 'http://localhost:8080'
      get '/'
      expect(last_response.status).to eq(200)
    end
  end
end
