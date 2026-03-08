# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'securerandom'
require 'json'

module OpenvoxMCP
  module Tools
    # Generate a cryptographically secure API key for HTTP transport authentication.
    # The key is prefixed with ovmcp_ for identification.
    # When keyfile_path is provided, appends the hashed key to the keyfile.
    module GenerateApiKey
      PREFIX = 'ovmcp_'

      def self.call(key_name: nil, length: 32, keyfile_path: nil)
        length = clamp_length(length)
        key = "#{PREFIX}#{SecureRandom.urlsafe_base64(length)}"
        label = key_name || 'default'

        write_to_keyfile(key, label, keyfile_path) if keyfile_path

        ResponseHelper.success(
          "API key generated for '#{label}'",
          key: key,
          instructions: instructions(key, label, keyfile_path)
        )
      end

      def self.clamp_length(length)
        length.to_i.clamp(16, 64)
      end

      def self.write_to_keyfile(key, name, keyfile_path)
        path = Keyfile.create_if_missing(keyfile_path)
        keyfile = Keyfile.new(path)
        load_or_initialize(keyfile)
        key_hash = KeyHasher.hash_key(key)
        keyfile.add_key(name: name, key_hash: key_hash)
      end

      def self.load_or_initialize(keyfile)
        keyfile.load!
      rescue OpenvoxMCP::ConfigurationError
        # New keyfile with no enabled keys — that's fine for generation
      end

      def self.instructions(key, label, keyfile_path)
        if keyfile_path
          <<~TEXT
            Store this key securely — it will not be shown again.
            Hash appended to #{keyfile_path}.

            Set the key in your AI tool's configuration:
              Authorization: Bearer #{key}

            Key name: #{label}
            Key length: #{key.length} characters
          TEXT
        else
          <<~TEXT
            Store this key securely — it will not be shown again.

            Option 1: Environment variable
              export OPENVOX_MCP_API_KEY=#{key}

            Option 2: Config file (.openvox-mcp.yml)
              http:
                authentication:
                  type: api_key
                  # Set OPENVOX_MCP_API_KEY env var to this value

            Key name: #{label}
            Key length: #{key.length} characters
          TEXT
        end
      end
    end
  end
end
