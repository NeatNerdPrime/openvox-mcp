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

          # Check deny-list first (blocks both read and write)
          if DenyList.denied?(path)
            category = DenyList.denial_category(path)
            patterns = DenyList.matching_patterns(path)

            return ResponseHelper.error(
              'Access denied — file matches security deny-list',
              {
                path: path,
                operation: operation,
                allowed: false,
                reason: 'deny_list',
                category: category.to_s,
                matching_patterns: patterns
              }
            )
          end

          # Check protected files (blocks write, allows read)
          if ProtectedFiles.protected?(path)
            reason = ProtectedFiles.protection_reason(path)
            if operation == 'write'
              return ResponseHelper.error(
                'Write access denied — file is protected',
                {
                  path: path,
                  operation: operation,
                  allowed: false,
                  reason: 'protected_file',
                  protection_reason: reason,
                  read_allowed: true
                }
              )
            else
              return ResponseHelper.success(
                'Read access allowed — file is protected (read-only)',
                {
                  path: path,
                  operation: operation,
                  allowed: true,
                  protected: true,
                  protection_reason: reason,
                  write_allowed: false
                }
              )
            end
          end

          # File is accessible
          ResponseHelper.success(
            'Access allowed',
            {
              path: path,
              operation: operation,
              allowed: true,
              protected: false,
              on_deny_list: false
            }
          )
        end
      end
    end
  end
end
