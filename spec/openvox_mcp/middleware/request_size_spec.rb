# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'spec_helper'
require 'rack/test'

RSpec.describe OpenvoxMCP::Middleware::RequestSize do
  include Rack::Test::Methods

  let(:inner_app) { ->(_env) { [200, { 'content-type' => 'application/json' }, ['ok']] } }
  let(:max_size) { 100 }
  let(:app) { described_class.new(inner_app, max_size: max_size) }

  before { allow(OpenvoxMCP::SecurityLogger).to receive(:request_rejected) }

  describe 'when Content-Length exceeds limit' do
    it 'returns 413' do
      header 'Content-Length', '200'
      post '/', 'x' * 200
      expect(last_response.status).to eq(413)
    end

    it 'returns JSON error body' do
      header 'Content-Length', '200'
      post '/', 'x' * 200
      body = JSON.parse(last_response.body)
      expect(body['error']['message']).to include('Payload too large')
    end

    it 'logs the rejection' do
      expect(OpenvoxMCP::SecurityLogger).to receive(:request_rejected)
      header 'Content-Length', '200'
      post '/', 'x' * 200
    end
  end

  describe 'when body size exceeds limit without Content-Length' do
    it 'returns 413' do
      post '/', 'x' * 200
      expect(last_response.status).to eq(413)
    end
  end

  describe 'when request is within limit' do
    it 'passes through to the app' do
      header 'Content-Length', '5'
      post '/', 'hello'
      expect(last_response.status).to eq(200)
    end
  end

  describe 'when no body is present' do
    it 'passes through to the app' do
      get '/'
      expect(last_response.status).to eq(200)
    end
  end
end
