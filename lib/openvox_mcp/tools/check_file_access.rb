# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'json'

module OpenvoxMCP
  module Tools
    # Check if a file can be accessed or modified by AI tools.
    module CheckFileAccess
      class << self
        def call(path:, operation: 'read')
          operation = operation.to_s.downcase

          return deny_list_response(path, operation) if DenyList.denied?(path)
          return protected_file_response(path, operation) if ProtectedFiles.protected?(path)

          ResponseHelper.success(
            'Access allowed',
            { path: path, operation: operation, allowed: true, protected: false, on_deny_list: false }
          )
        end

        private

        def deny_list_response(path, operation)
          ResponseHelper.finding(
            'Access denied — file matches security deny-list',
            {
              path: path, operation: operation, allowed: false,
              reason: 'deny_list', category: DenyList.denial_category(path).to_s,
              matching_patterns: DenyList.matching_patterns(path),
              remediation: 'This file is on the security deny-list and cannot be accessed'
            }
          )
        end

        def protected_file_response(path, operation)
          reason = ProtectedFiles.protection_reason(path)

          if ProtectedFiles.append_only?(path) && operation == 'write'
            append_only_response(path, operation, reason)
          elsif operation == 'write'
            protected_write_denied(path, operation, reason)
          else
            protected_read_allowed(path, operation, reason)
          end
        end

        def append_only_response(path, operation, reason)
          ResponseHelper.success(
            'Direct write denied — use record_provenance tool to append entries',
            {
              path: path, operation: operation, allowed: false,
              append_via_tool: true, tool: 'record_provenance',
              protection_reason: reason,
              remediation: 'Use the record_provenance tool to append entries'
            }
          )
        end

        def protected_write_denied(path, operation, reason)
          ResponseHelper.finding(
            'Write access denied — file is protected',
            {
              path: path, operation: operation, allowed: false,
              reason: 'protected_file', protection_reason: reason, read_allowed: true,
              remediation: 'This file is governance-protected. Modify it via a human-authored commit.'
            }
          )
        end

        def protected_read_allowed(path, operation, reason)
          ResponseHelper.success(
            'Read access allowed — file is protected (read-only)',
            {
              path: path, operation: operation, allowed: true,
              protected: true, protection_reason: reason, write_allowed: false
            }
          )
        end
      end
    end
  end
end
