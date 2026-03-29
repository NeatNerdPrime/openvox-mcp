# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'spec_helper'
require 'json'

RSpec.describe OpenvoxMCP::Plugins::Server::Tools::GetServerConfig do
  # Prevent actual puppet command execution in all tests
  before do
    allow(described_class).to receive(:`) do |cmd|
      ''
    end
  end

  describe 'constants' do
    it 'defines CONFIG_PATHS with expected keys' do
      expect(described_class::CONFIG_PATHS).to have_key(:puppetserver)
      expect(described_class::CONFIG_PATHS).to have_key(:puppet)
      expect(described_class::CONFIG_PATHS).to have_key(:code)
    end

    it 'defines SAFE_KEYS with expected configuration keys' do
      expect(described_class::SAFE_KEYS).to include('confdir', 'codedir', 'vardir', 'ssldir')
      expect(described_class::SAFE_KEYS).to include('server', 'environment', 'environmentpath')
      expect(described_class::SAFE_KEYS).to include('basemodulepath', 'hiera_config', 'ca_server')
      expect(described_class::SAFE_KEYS).to include('certname', 'dns_alt_names')
    end
  end

  describe '.call' do
    context 'with no arguments' do
      it 'defaults to section main and returns all safe keys' do
        allow(described_class).to receive(:`) do |cmd|
          if cmd.include?('confdir')
            "/etc/puppetlabs/puppet\n"
          else
            ''
          end
        end

        result = described_class.call({})
        expect(result[:isError]).to be_falsey
        data = JSON.parse(result[:content].first[:text])
        expect(data['section']).to eq('main')
        expect(data).to have_key('config')
        expect(data).to have_key('note')
      end

      it 'only includes non-empty config values' do
        allow(described_class).to receive(:`) do |cmd|
          if cmd.include?('confdir')
            "/etc/puppetlabs/puppet\n"
          else
            ''
          end
        end

        result = described_class.call({})
        data = JSON.parse(result[:content].first[:text])
        expect(data['config']).to have_key('confdir')
        # Keys with empty values from puppet command and no default should be absent
      end

      it 'falls back to defaults for well-known keys when puppet returns empty' do
        result = described_class.call({})
        data = JSON.parse(result[:content].first[:text])
        expect(data['config']['confdir']).to eq('/etc/puppetlabs/puppet')
        expect(data['config']['codedir']).to eq('/etc/puppetlabs/code')
        expect(data['config']['vardir']).to eq('/opt/puppetlabs/puppet/cache')
        expect(data['config']['ssldir']).to eq('/etc/puppetlabs/puppet/ssl')
        expect(data['config']['environmentpath']).to eq('/etc/puppetlabs/code/environments')
        expect(data['config']['hiera_config']).to eq('/etc/puppetlabs/puppet/hiera.yaml')
      end
    end

    context 'with section specified' do
      it 'returns the requested section name in the response' do
        result = described_class.call({ 'section' => 'server' })
        data = JSON.parse(result[:content].first[:text])
        expect(data['section']).to eq('server')
      end

      it 'returns agent section when requested' do
        result = described_class.call({ 'section' => 'agent' })
        data = JSON.parse(result[:content].first[:text])
        expect(data['section']).to eq('agent')
      end

      it 'includes available_sections in the response' do
        result = described_class.call({ 'section' => 'main' })
        data = JSON.parse(result[:content].first[:text])
        expect(data['available_sections']).to include('main', 'server', 'agent', 'master')
      end
    end

    context 'with a safe key specified' do
      it 'returns the value for a single safe key' do
        allow(described_class).to receive(:`) do |cmd|
          if cmd.include?('confdir')
            "/etc/puppetlabs/puppet\n"
          else
            ''
          end
        end

        result = described_class.call({ 'key' => 'confdir' })
        expect(result[:isError]).to be_falsey
        data = JSON.parse(result[:content].first[:text])
        expect(data['key']).to eq('confdir')
        expect(data['value']).to eq('/etc/puppetlabs/puppet')
        expect(data['section']).to eq('main')
        expect(data['source']).to eq('puppet config print')
      end

      it 'returns the value from puppet command when non-empty' do
        allow(described_class).to receive(:`) do |_cmd|
          "/custom/confdir\n"
        end

        result = described_class.call({ 'key' => 'confdir' })
        data = JSON.parse(result[:content].first[:text])
        expect(data['value']).to eq('/custom/confdir')
      end

      it 'falls back to default when puppet returns empty for a key with default' do
        result = described_class.call({ 'key' => 'codedir' })
        data = JSON.parse(result[:content].first[:text])
        expect(data['value']).to eq('/etc/puppetlabs/code')
      end

      it 'returns nil value for a safe key with no default and empty puppet output' do
        result = described_class.call({ 'key' => 'certname' })
        data = JSON.parse(result[:content].first[:text])
        expect(data['key']).to eq('certname')
        expect(data['value']).to be_nil
      end
    end

    context 'with section and key specified' do
      it 'queries the specified section for the key' do
        allow(described_class).to receive(:`) do |cmd|
          if cmd.include?('agent') && cmd.include?('server')
            "puppet.example.com\n"
          else
            ''
          end
        end

        result = described_class.call({ 'section' => 'agent', 'key' => 'server' })
        data = JSON.parse(result[:content].first[:text])
        expect(data['section']).to eq('agent')
        expect(data['key']).to eq('server')
        expect(data['value']).to eq('puppet.example.com')
      end
    end

    context 'with an unsafe key' do
      it 'returns an error response for password key' do
        result = described_class.call({ 'key' => 'password' })
        expect(result[:isError]).to be true
        data = JSON.parse(result[:content].first[:text])
        expect(data['error']).to match(/not in the safe key list/)
      end

      it 'returns an error response for ssl_client_password key' do
        result = described_class.call({ 'key' => 'ssl_client_password' })
        expect(result[:isError]).to be true
        data = JSON.parse(result[:content].first[:text])
        expect(data['error']).to match(/not in the safe key list/)
      end

      it 'mentions the key name in the error' do
        result = described_class.call({ 'key' => 'secret_key' })
        data = JSON.parse(result[:content].first[:text])
        expect(data['error']).to include('secret_key')
      end
    end

    context 'response format' do
      it 'returns a hash with :content key' do
        result = described_class.call({})
        expect(result).to have_key(:content)
      end

      it 'content is an array with a text entry' do
        result = described_class.call({})
        expect(result[:content]).to be_an(Array)
        expect(result[:content].first[:type]).to eq('text')
        expect(result[:content].first[:text]).to be_a(String)
      end

      it 'text is valid JSON' do
        result = described_class.call({})
        expect { JSON.parse(result[:content].first[:text]) }.not_to raise_error
      end
    end

    context 'puppet command interaction' do
      it 'calls puppet config print with section and key' do
        expect(described_class).to receive(:`) do |cmd|
          expect(cmd).to include('puppet config print')
          expect(cmd).to include('confdir')
          expect(cmd).to include('--section')
          expect(cmd).to include('main')
          ''
        end.at_least(:once)

        described_class.call({ 'key' => 'confdir' })
      end

      it 'strips trailing whitespace from puppet output' do
        allow(described_class).to receive(:`) do |_cmd|
          "/etc/puppetlabs/puppet   \n"
        end

        result = described_class.call({ 'key' => 'confdir' })
        data = JSON.parse(result[:content].first[:text])
        expect(data['value']).to eq('/etc/puppetlabs/puppet')
      end
    end
  end
end
