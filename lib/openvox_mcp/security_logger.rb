# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'semantic_logger'

module OpenvoxMCP
  # Thin wrapper around SemanticLogger for security event logging.
  # Supports three output modes: color (terminal), json (structured), text (plain).
  # Supports three levels: failures (default), all, audit.
  module SecurityLogger
    LOGGER_NAME = 'openvox_mcp.security'

    class << self
      def setup(config)
        @config = config
        @logger = SemanticLogger[LOGGER_NAME]
        configure_appender(config)
      end

      def auth_failure(ip:, reason:)
        logger.warn('Authentication failure', ip: ip, reason: reason, event: 'auth_failure')
      end

      def auth_success(ip:, client:)
        return unless log_all_events?

        logger.info('Authentication success', ip: ip, client: client, event: 'auth_success')
      end

      def origin_rejected(ip:, origin:)
        logger.warn('Origin rejected', ip: ip, origin: origin, event: 'origin_rejected')
      end

      def rate_limited(ip:, key: nil)
        logger.warn('Rate limited', ip: ip, key: key, event: 'rate_limited')
      end

      def request_rejected(ip:, reason:)
        logger.warn('Request rejected', ip: ip, reason: reason, event: 'request_rejected')
      end

      private

      def logger
        @logger || SemanticLogger[LOGGER_NAME]
      end

      def log_all_events?
        return true unless @config

        %w[all audit].include?(@config.level)
      end

      def configure_appender(config)
        SemanticLogger.default_level = :info
        return if SemanticLogger.appenders.any?

        add_output_appender(config.output)
        add_syslog_appender if config.syslog_enabled
      end

      def add_output_appender(output)
        case output
        when 'json'
          SemanticLogger.add_appender(io: $stderr, formatter: :json)
        when 'text'
          SemanticLogger.add_appender(io: $stderr, formatter: :default)
        else
          SemanticLogger.add_appender(io: $stderr, formatter: :color)
        end
      end

      def add_syslog_appender
        SemanticLogger.add_appender(appender: :syslog, facility: 'auth')
      end
    end
  end
end
