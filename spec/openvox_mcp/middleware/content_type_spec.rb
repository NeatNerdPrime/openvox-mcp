# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'spec_helper'
require 'rack/test'

RSpec.describe OpenvoxMCP::Middleware::ContentType do
  include Rack::Test::Methods

  let(:inner_app) { ->(_env) { [200, { 'content-type' => 'application/json' }, ['ok']] } }
  let(:app) { described_class.new(inner_app) }

  before { allow(OpenvoxMCP::SecurityLogger).to receive(:request_rejected) }

  describe 'POST with correct content type' do
    it 'passes through' do
      header 'Content-Type', 'application/json'
      post '/', '{"test":true}'
      expect(last_response.status).to eq(200)
    end
  end

  describe 'POST with charset suffix' do
    it 'passes through' do
      header 'Content-Type', 'application/json; charset=utf-8'
      post '/', '{"test":true}'
      expect(last_response.status).to eq(200)
    end
  end

  describe 'POST with wrong content type' do
    it 'returns 415' do
      header 'Content-Type', 'text/plain'
      post '/', 'hello'
      expect(last_response.status).to eq(415)
    end

    it 'returns JSON error body' do
      header 'Content-Type', 'text/plain'
      post '/', 'hello'
      body = JSON.parse(last_response.body)
      expect(body['error']['message']).to include('Content-Type must be application/json')
    end

    it 'logs the rejection' do
      expect(OpenvoxMCP::SecurityLogger).to receive(:request_rejected)
      header 'Content-Type', 'text/plain'
      post '/', 'hello'
    end
  end

  describe 'POST with no content type' do
    it 'returns 415' do
      post '/', 'hello'
      expect(last_response.status).to eq(415)
    end
  end

  describe 'GET requests' do
    it 'passes through regardless of content type' do
      get '/'
      expect(last_response.status).to eq(200)
    end
  end

  describe 'DELETE requests' do
    it 'passes through regardless of content type' do
      delete '/'
      expect(last_response.status).to eq(200)
    end
  end
end
