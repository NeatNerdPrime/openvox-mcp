# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

module OpenvoxMCP
  module Plugins
    module Puppet
      # CR-1: Puppet presence detection.
      #
      # Detects puppet binary OR voxbox container. Errors and fails if
      # neither is found — no fallback mode, no degraded operation.
      module PuppetPresence
        class PuppetNotFoundError < StandardError
          def initialize
            super(
              'Puppet installation not found. Either install puppet/openvox ' \
              'binary or configure a voxbox container. ' \
              'See: https://github.com/OpenVoxProject/openvox-mcp#puppet-setup'
            )
          end
        end

        class << self
          # Ensure puppet is available, raise if not (CR-1: no fallback)
          def ensure!
            return if available?

            raise PuppetNotFoundError
          end

          # Check if puppet is available via any method
          def available?
            binary_available? || container_available?
          end

          # Check if puppet binary is on PATH or configured
          def binary_available?
            return @binary_available unless @binary_available.nil?

            @binary_available = !binary_path.nil?
          end

          # Check if voxbox container is available
          def container_available?
            return @container_available unless @container_available.nil?

            @container_available = detect_container
          end

          # Returns the puppet command to use (binary path or container exec wrapper)
          def puppet_command
            if binary_available?
              binary_path
            elsif container_available?
              container_command
            end
          end

          # Execute a puppet command and return [output, exit_status]
          def execute(*args)
            ensure!

            cmd = build_command(*args)
            output = `#{cmd} 2>&1`
            [output, $CHILD_STATUS.exitstatus]
          end

          # Reset cached state (for testing)
          def reset!
            @binary_available = nil
            @container_available = nil
            @binary_path = nil
            @container_image = nil
          end

          # Provide status summary
          def status
            {
              available: available?,
              mode: detection_mode,
              puppet_command: puppet_command,
              binary_path: binary_available? ? binary_path : nil,
              container_image: container_available? ? @container_image : nil
            }
          end

          private

          def detection_mode
            if binary_available?
              :binary
            elsif container_available?
              :container
            else
              :none
            end
          end

          def binary_path
            return @binary_path if defined?(@binary_path) && @binary_path

            # Check configuration first
            config = Puppet.configuration
            if config&.puppet_binary_path && File.executable?(config.puppet_binary_path)
              @binary_path = config.puppet_binary_path
              return @binary_path
            end

            # Search PATH
            @binary_path = find_executable('puppet')
          end

          def find_executable(name)
            ENV['PATH']&.split(File::PATH_SEPARATOR)&.each do |dir|
              path = File.join(dir, name)
              return path if File.executable?(path) && !File.directory?(path)
            end
            nil
          end

          def detect_container
            config = Puppet.configuration
            return false unless config&.container_mode

            @container_image = config.container_image || 'ghcr.io/openvoxproject/voxbox:latest'

            # Check if container runtime is available
            docker_available? || podman_available?
          end

          def docker_available?
            system('which docker > /dev/null 2>&1')
          end

          def podman_available?
            system('which podman > /dev/null 2>&1')
          end

          def container_command
            runtime = if system('which docker > /dev/null 2>&1')
                        'docker'
                      else
                        'podman'
                      end
            "#{runtime} run --rm #{@container_image} puppet"
          end

          def build_command(*args)
            base = puppet_command
            escaped_args = args.map { |a| Shellwords.escape(a) }
            "#{base} #{escaped_args.join(' ')}"
          end
        end
      end
    end
  end
end
