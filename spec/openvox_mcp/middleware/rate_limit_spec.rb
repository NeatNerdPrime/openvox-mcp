# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'spec_helper'
require 'rack/test'

RSpec.describe OpenvoxMCP::Middleware::RateLimit do
  include Rack::Test::Methods

  let(:inner_app) { ->(_env) { [200, { 'content-type' => 'application/json' }, ['ok']] } }
  let(:config) do
    cfg = OpenvoxMCP::RateLimitConfig.new
    cfg.unauthenticated_rpm = 3
    cfg.authenticated_rpm = 5
    cfg.cleanup_interval = 1000
    cfg
  end
  let(:app) { described_class.new(inner_app, config: config) }

  before { allow(OpenvoxMCP::SecurityLogger).to receive(:rate_limited) }

  describe 'within rate limit' do
    it 'allows requests' do
      get '/'
      expect(last_response.status).to eq(200)
    end
  end

  describe 'exceeding unauthenticated rate limit' do
    it 'returns 429 after limit exceeded' do
      4.times { get '/' }
      expect(last_response.status).to eq(429)
    end

    it 'includes Retry-After header' do
      4.times { get '/' }
      expect(last_response.headers['retry-after']).to eq('60')
    end

    it 'returns JSON error body' do
      4.times { get '/' }
      body = JSON.parse(last_response.body)
      expect(body['error']['message']).to eq('Too many requests')
    end

    it 'logs rate limited events' do
      expect(OpenvoxMCP::SecurityLogger).to receive(:rate_limited)
      4.times { get '/' }
    end
  end

  describe 'implementation validation' do
    it 'raises error for rack_attack implementation' do
      config.implementation = 'rack_attack'
      expect { described_class.new(inner_app, config: config) }
        .to raise_error(OpenvoxMCP::ConfigurationError, /rack-attack/)
    end

    it 'accepts proxy implementation silently' do
      config.implementation = 'proxy'
      expect { described_class.new(inner_app, config: config) }.not_to raise_error
    end
  end

  describe 'bucket cleanup' do
    it 'does not raise errors during cleanup' do
      config.cleanup_interval = 1
      rate_app = described_class.new(inner_app, config: config)
      env = Rack::MockRequest.env_for('/')
      expect { rate_app.call(env) }.not_to raise_error
    end
  end
end
