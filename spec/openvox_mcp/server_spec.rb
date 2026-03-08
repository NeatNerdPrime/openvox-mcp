# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'spec_helper'
require 'rack'
require 'rack/test'

RSpec.describe OpenvoxMCP::Server do
  describe '.build' do
    it 'creates an MCP server with governance tools' do
      server = described_class.build
      expect(server.tools.size).to be >= 9
    end

    it 'includes generate_api_key tool' do
      server = described_class.build
      names = server.tools.map { |tool| tool.is_a?(Array) ? tool.first : tool.to_s }
      expect(names.join(' ')).to include('generate_api_key')
    end
  end

  describe 'host binding validation' do
    it 'allows localhost by default' do
      config = OpenvoxMCP.configuration
      config.http_host = 'localhost'
      expect { described_class.send(:validate_host_binding, config, false) }.not_to raise_error
    end

    it 'allows 127.0.0.1 by default' do
      config = OpenvoxMCP.configuration
      config.http_host = '127.0.0.1'
      expect { described_class.send(:validate_host_binding, config, false) }.not_to raise_error
    end

    it 'allows remote with allow_remote flag' do
      config = OpenvoxMCP.configuration
      config.http_host = '0.0.0.0'
      expect { described_class.send(:validate_host_binding, config, true) }.not_to raise_error
    end
  end

  describe 'middleware stack' do
    let(:inner_app) { ->(_env) { [200, { 'content-type' => 'application/json' }, ['ok']] } }

    it 'builds rack app with security middleware' do
      security = OpenvoxMCP::HttpSecurityConfig.new
      security.authentication.type = 'none'
      security.origin.suppress_default_warning = true
      rack_app = described_class.send(:build_rack_app, inner_app, security)
      expect(rack_app).to respond_to(:call)
    end
  end
end
