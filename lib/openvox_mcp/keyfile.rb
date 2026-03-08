# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'yaml'
require 'time'
require 'fileutils'

module OpenvoxMCP
  # Parser and manager for the multi-key authentication keyfile.
  # Loads, validates, and provides lookup for API key entries.
  # Supports SIGHUP-based reload with error recovery.
  class Keyfile
    VERSION = '1.0'
    MAX_PERMISSIONS = 0o400
    SOFT_KEY_LIMIT = 50
    EXPIRY_WARNING_DAYS = 7

    attr_reader :path, :keys

    def initialize(path)
      @path = File.expand_path(path)
      @keys = []
      @mutex = Mutex.new
    end

    def load!
      validate_file_exists
      validate_permissions
      parse_and_load
      warn_key_count
      warn_expiring_keys
      self
    end

    def reload!
      @mutex.synchronize { safe_reload }
    end

    def find_key(plaintext, hmac_secret: nil)
      @mutex.synchronize { lookup_key(plaintext, hmac_secret) }
    end

    def enabled_keys
      @mutex.synchronize { @keys.select { |k| k[:enabled] } }
    end

    def add_key(name:, key_hash:, algo: KeyHasher::DEFAULT_ALGORITHM, expires_at: nil)
      entry = build_entry(name: name, key_hash: key_hash, algo: algo, expires_at: expires_at)
      @mutex.synchronize { append_and_save(entry) }
    end

    def revoke_key(name)
      @mutex.synchronize { update_key_enabled(name, false) }
    end

    def self.create_if_missing(path)
      expanded = File.expand_path(path)
      return expanded if File.exist?(expanded)

      write_empty_keyfile(expanded)
      expanded
    end

    private_class_method def self.write_empty_keyfile(path)
      FileUtils.mkdir_p(File.dirname(path))
      data = { 'version' => VERSION, 'keys' => [] }
      File.write(path, YAML.dump(data))
      File.chmod(MAX_PERMISSIONS, path)
    end

    private

    def validate_file_exists
      return if File.exist?(@path)

      raise OpenvoxMCP::ConfigurationError,
            "Keyfile not found: #{@path}. Run --generate-key --name NAME to create one."
    end

    def validate_permissions
      mode = File.stat(@path).mode & 0o777
      return unless mode > MAX_PERMISSIONS

      raise OpenvoxMCP::ConfigurationError,
            "Keyfile permissions too open (#{format('%04o', mode)}). Required: 0400 or stricter. " \
            "Fix with: chmod 0400 #{@path}"
    end

    def parse_and_load
      data = YAML.safe_load_file(@path, permitted_classes: [Time])
      validate_keyfile_data(data)
      @keys = parse_keys(data['keys'] || [])
      validate_has_enabled_keys
    end

    def validate_keyfile_data(data)
      return if data.is_a?(Hash) && data['version']

      raise OpenvoxMCP::ConfigurationError,
            "Invalid keyfile format: missing 'version' field in #{@path}"
    end

    def validate_has_enabled_keys
      return if @keys.any? { |k| k[:enabled] }

      raise OpenvoxMCP::ConfigurationError,
            "No enabled keys in keyfile #{@path}. Run --generate-key --name NAME to add one."
    end

    def parse_keys(entries)
      entries.map { |entry| parse_key_entry(entry) }
    end

    def parse_key_entry(entry)
      {
        name: entry['name'],
        algo: entry['algo'] || KeyHasher::DEFAULT_ALGORITHM,
        key_hash: entry['key_hash'],
        created_at: entry['created_at'],
        expires_at: parse_time(entry['expires_at']),
        enabled: entry.fetch('enabled', true)
      }
    end

    def parse_time(value)
      return nil if value.nil?

      value.is_a?(Time) ? value : Time.parse(value.to_s)
    end

    def warn_key_count
      count = @keys.length
      return unless count > SOFT_KEY_LIMIT

      warn "[openvox-mcp] WARNING: #{count} keys loaded — " \
           "consider OAuth 2.1 for deployments with >#{SOFT_KEY_LIMIT} keys"
    end

    def warn_expiring_keys
      now = Time.now
      threshold = now + (EXPIRY_WARNING_DAYS * 86_400)
      @keys.each do |key|
        next unless key[:enabled] && key[:expires_at]
        next unless key[:expires_at] > now && key[:expires_at] < threshold

        days = ((key[:expires_at] - now) / 86_400).ceil
        label = days == 1 ? '1 day' : "#{days} days"
        warn "[openvox-mcp] WARNING: Key '#{key[:name]}' expires in #{label}"
      end
    end

    def safe_reload
      previous_keys = @keys.dup
      parse_and_load
      warn_key_count
      warn_expiring_keys
    rescue StandardError => e
      @keys = previous_keys
      warn "[openvox-mcp] ERROR: Keyfile reload failed: #{e.message}. Keeping previous keys."
    end

    def lookup_key(plaintext, hmac_secret)
      now = Time.now
      @keys.each do |key|
        next unless key[:enabled]
        next if key[:expires_at] && key[:expires_at] < now

        return key if KeyHasher.verify_key(plaintext, key[:key_hash], algo: key[:algo], hmac_secret: hmac_secret)
      end
      nil
    end

    def build_entry(name:, key_hash:, algo:, expires_at:)
      {
        name: name,
        algo: algo,
        key_hash: key_hash,
        created_at: Time.now.utc.strftime('%Y-%m-%d'),
        expires_at: expires_at,
        enabled: true
      }
    end

    def append_and_save(entry)
      @keys << entry
      write_keyfile
    end

    def update_key_enabled(name, enabled)
      key = @keys.find { |k| k[:name] == name }
      raise OpenvoxMCP::ConfigurationError, "Key not found: #{name}" unless key

      key[:enabled] = enabled
      write_keyfile
    end

    def write_keyfile
      data = {
        'version' => VERSION,
        'keys' => @keys.map { |k| serialize_key(k) }
      }
      File.chmod(0o600, @path) if File.exist?(@path)
      File.write(@path, YAML.dump(data))
      File.chmod(MAX_PERMISSIONS, @path)
    end

    def serialize_key(key)
      entry = {
        'name' => key[:name],
        'algo' => key[:algo],
        'key_hash' => key[:key_hash],
        'created_at' => key[:created_at].to_s,
        'enabled' => key[:enabled]
      }
      entry['expires_at'] = key[:expires_at].strftime('%Y-%m-%d') if key[:expires_at]
      entry
    end
  end
end
