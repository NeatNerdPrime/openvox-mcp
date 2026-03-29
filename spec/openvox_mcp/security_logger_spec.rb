# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'spec_helper'

RSpec.describe OpenvoxMCP::SecurityLogger do
  # Config struct for tests
  let(:config_all) do
    Struct.new(:level, :output, :syslog_enabled).new('all', 'color', false)
  end

  let(:config_audit) do
    Struct.new(:level, :output, :syslog_enabled).new('audit', 'color', false)
  end

  let(:config_failures) do
    Struct.new(:level, :output, :syslog_enabled).new('failures', 'color', false)
  end

  let(:config_json) do
    Struct.new(:level, :output, :syslog_enabled).new('all', 'json', false)
  end

  let(:config_text) do
    Struct.new(:level, :output, :syslog_enabled).new('all', 'text', false)
  end

  let(:config_syslog) do
    Struct.new(:level, :output, :syslog_enabled).new('all', 'color', true)
  end

  let(:mock_logger) { instance_double(SemanticLogger::Logger) }

  before do
    # Clear instance variables between tests
    described_class.instance_variable_set(:@config, nil)
    described_class.instance_variable_set(:@logger, nil)

    # Stub SemanticLogger class methods used in setup
    allow(SemanticLogger).to receive(:default_level=)
    allow(SemanticLogger).to receive(:appenders).and_return([])
    allow(SemanticLogger).to receive(:add_appender)
    allow(SemanticLogger).to receive(:[]).and_return(mock_logger)

    allow(mock_logger).to receive(:warn)
    allow(mock_logger).to receive(:info)
  end

  describe '.setup' do
    it 'stores the config' do
      described_class.setup(config_all)
      expect(described_class.instance_variable_get(:@config)).to eq(config_all)
    end

    it 'initializes the logger via SemanticLogger[]' do
      expect(SemanticLogger).to receive(:[]).with(described_class::LOGGER_NAME).and_return(mock_logger)
      described_class.setup(config_all)
    end

    it 'sets SemanticLogger default_level to :info' do
      expect(SemanticLogger).to receive(:default_level=).with(:info)
      described_class.setup(config_all)
    end

    it 'adds an appender when none exist' do
      allow(SemanticLogger).to receive(:appenders).and_return([])
      expect(SemanticLogger).to receive(:add_appender)
      described_class.setup(config_all)
    end

    it 'does not add an appender when one already exists' do
      allow(SemanticLogger).to receive(:appenders).and_return([double('appender')])
      expect(SemanticLogger).not_to receive(:add_appender)
      described_class.setup(config_all)
    end
  end

  describe '.auth_failure' do
    before { described_class.setup(config_failures) }

    it 'logs a warning with ip, reason, and event' do
      expect(mock_logger).to receive(:warn).with(
        'Authentication failure',
        hash_including(ip: '1.2.3.4', reason: 'bad token', event: 'auth_failure')
      )
      described_class.auth_failure(ip: '1.2.3.4', reason: 'bad token')
    end
  end

  describe '.auth_success' do
    context 'when level is all' do
      before { described_class.setup(config_all) }

      it 'logs an info message' do
        expect(mock_logger).to receive(:info).with(
          'Authentication success',
          hash_including(ip: '1.2.3.4', client: 'my-client', event: 'auth_success')
        )
        described_class.auth_success(ip: '1.2.3.4', client: 'my-client')
      end
    end

    context 'when level is audit' do
      before { described_class.setup(config_audit) }

      it 'logs an info message' do
        expect(mock_logger).to receive(:info).with(
          'Authentication success',
          hash_including(event: 'auth_success')
        )
        described_class.auth_success(ip: '1.2.3.4', client: 'my-client')
      end
    end

    context 'when level is failures' do
      before { described_class.setup(config_failures) }

      it 'does NOT log auth_success' do
        expect(mock_logger).not_to receive(:info)
        described_class.auth_success(ip: '1.2.3.4', client: 'my-client')
      end
    end

    context 'when no config is set' do
      before do
        described_class.instance_variable_set(:@config, nil)
        described_class.instance_variable_set(:@logger, mock_logger)
      end

      it 'logs auth_success (defaults to log all events)' do
        expect(mock_logger).to receive(:info)
        described_class.auth_success(ip: '1.2.3.4', client: 'my-client')
      end
    end
  end

  describe '.origin_rejected' do
    before { described_class.setup(config_failures) }

    it 'logs a warning with ip, origin, and event' do
      expect(mock_logger).to receive(:warn).with(
        'Origin rejected',
        hash_including(ip: '1.2.3.4', origin: 'http://evil.example.com', event: 'origin_rejected')
      )
      described_class.origin_rejected(ip: '1.2.3.4', origin: 'http://evil.example.com')
    end
  end

  describe '.rate_limited' do
    before { described_class.setup(config_failures) }

    it 'logs a warning with ip and event when key is nil' do
      expect(mock_logger).to receive(:warn).with(
        'Rate limited',
        hash_including(ip: '1.2.3.4', key: nil, event: 'rate_limited')
      )
      described_class.rate_limited(ip: '1.2.3.4')
    end

    it 'logs a warning with key when provided' do
      expect(mock_logger).to receive(:warn).with(
        'Rate limited',
        hash_including(ip: '1.2.3.4', key: 'api_key_xyz', event: 'rate_limited')
      )
      described_class.rate_limited(ip: '1.2.3.4', key: 'api_key_xyz')
    end
  end

  describe '.request_rejected' do
    before { described_class.setup(config_failures) }

    it 'logs a warning with ip, reason, and event' do
      expect(mock_logger).to receive(:warn).with(
        'Request rejected',
        hash_including(ip: '10.0.0.1', reason: 'oversized payload', event: 'request_rejected')
      )
      described_class.request_rejected(ip: '10.0.0.1', reason: 'oversized payload')
    end
  end

  describe 'configure_appender' do
    context 'with json output' do
      it 'adds an appender with json formatter' do
        expect(SemanticLogger).to receive(:add_appender).with(io: $stderr, formatter: :json)
        described_class.setup(config_json)
      end
    end

    context 'with text output' do
      it 'adds an appender with default formatter' do
        expect(SemanticLogger).to receive(:add_appender).with(io: $stderr, formatter: :default)
        described_class.setup(config_text)
      end
    end

    context 'with color output (default)' do
      it 'adds an appender with color formatter' do
        expect(SemanticLogger).to receive(:add_appender).with(io: $stderr, formatter: :color)
        described_class.setup(config_all)
      end
    end

    context 'with unknown output value' do
      it 'falls back to color formatter' do
        config = Struct.new(:level, :output, :syslog_enabled).new('all', 'unknown_output', false)
        expect(SemanticLogger).to receive(:add_appender).with(io: $stderr, formatter: :color)
        described_class.setup(config)
      end
    end
  end

  describe 'syslog appender' do
    context 'when syslog_enabled is true' do
      it 'adds a syslog appender with auth facility' do
        expect(SemanticLogger).to receive(:add_appender).with(io: $stderr, formatter: :color)
        expect(SemanticLogger).to receive(:add_appender).with(appender: :syslog, facility: 'auth')
        described_class.setup(config_syslog)
      end
    end

    context 'when syslog_enabled is false' do
      it 'does not add a syslog appender' do
        # Only the output appender should be added, not a syslog one
        expect(SemanticLogger).to receive(:add_appender).once.with(io: $stderr, formatter: :color)
        described_class.setup(config_all)
      end
    end
  end

  describe 'logger fallback' do
    it 'falls back to SemanticLogger[] when @logger is nil' do
      described_class.instance_variable_set(:@logger, nil)
      described_class.instance_variable_set(:@config, config_failures)
      expect(SemanticLogger).to receive(:[]).with(described_class::LOGGER_NAME).and_return(mock_logger)
      allow(mock_logger).to receive(:warn)
      described_class.auth_failure(ip: '1.2.3.4', reason: 'test')
    end
  end

  describe 'LOGGER_NAME constant' do
    it 'is openvox_mcp.security' do
      expect(described_class::LOGGER_NAME).to eq('openvox_mcp.security')
    end
  end
end
