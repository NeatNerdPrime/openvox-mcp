# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'spec_helper'
require 'tempfile'
require 'fileutils'
require 'open3'

# Regression tests for CLI key management commands.
# These test the full bin/openvox-mcp-server entry point as a subprocess,
# verifying that keyfile path resolution works correctly from config files,
# environment variables, and explicit --keyfile flags.
#
# Background: In v0.3.0, key management commands resolved keyfile_path as a
# relative filename before config was loaded, causing failures on package
# installs where CWD is / and the keyfile lives under /opt/openvox-mcp/var/keys/.
RSpec.describe OpenvoxMCP do # rubocop:disable RSpec/SpecFilePathFormat
  let(:tmpdir) { Dir.mktmpdir }
  let(:keyfile_path) { File.join(tmpdir, 'test-keys.yml') }
  let(:config_path) { File.join(tmpdir, 'openvox-mcp.yml') }
  let(:bin_path) { File.expand_path('../../bin/openvox-mcp-server', __dir__) }

  before do
    # Write a config file that points to our test keyfile (absolute path).
    # This simulates the package install config at /etc/openvox-mcp/openvox-mcp.yml.
    File.write(config_path, YAML.dump({
                                        'http' => {
                                          'authentication' => {
                                            'type' => 'api_key',
                                            'keyfile_path' => keyfile_path
                                          }
                                        }
                                      }))
  end

  after { FileUtils.rm_rf(tmpdir) }

  # Helper: run CLI command with config env var set and capture output.
  # Uses a CWD that is NOT the project root to simulate package runtime.
  def run_cli(*args, env: {})
    cmd_env = { 'OPENVOX_MCP_CONFIG' => config_path }.merge(env)
    stdout, stderr, status = Open3.capture3(
      cmd_env,
      RbConfig.ruby, bin_path, *args,
      chdir: tmpdir
    )
    [stdout, stderr, status]
  end

  describe '--generate-key' do
    it 'generates a key and creates keyfile at config-specified path' do
      _stdout, stderr, status = run_cli('--generate-key', '--name', 'test-client')

      expect(status.exitstatus).to eq(0)
      expect(stderr).to include("Key generated for 'test-client'")
      expect(File.exist?(keyfile_path)).to be(true)
    end

    it 'returns key with ovmcp_ prefix on stdout' do
      stdout, _stderr, _status = run_cli('--generate-key', '--name', 'prefix-test')
      expect(stdout.strip).to start_with('ovmcp_')
    end

    it 'creates keyfile with correct permissions (0400)' do
      run_cli('--generate-key', '--name', 'perm-test')

      mode = File.stat(keyfile_path).mode & 0o777
      expect(mode).to eq(0o400)
    end

    it 'generates key with default name when --name is omitted' do
      _stdout, stderr, status = run_cli('--generate-key')

      expect(status.exitstatus).to eq(0)
      expect(stderr).to include("Key generated for 'default'")
    end

    it 'appends second key to existing keyfile' do
      run_cli('--generate-key', '--name', 'first-client')
      run_cli('--generate-key', '--name', 'second-client')

      data = YAML.safe_load_file(keyfile_path)
      names = data['keys'].map { |k| k['name'] }
      expect(names).to contain_exactly('first-client', 'second-client')
    end

    it 'uses absolute keyfile path from config, not CWD-relative' do
      # Run from a directory that would fail if path were relative
      nested = File.join(tmpdir, 'deep', 'nested', 'dir')
      FileUtils.mkdir_p(nested)

      _stdout, _stderr, status = Open3.capture3(
        { 'OPENVOX_MCP_CONFIG' => config_path },
        RbConfig.ruby, bin_path, '--generate-key', '--name', 'nested-test',
        chdir: nested
      )

      expect(status.exitstatus).to eq(0)
      expect(File.exist?(keyfile_path)).to be(true)
    end

    it 'respects explicit --keyfile over config' do
      explicit_path = File.join(tmpdir, 'explicit-keys.yml')
      _stdout, _stderr, status = run_cli('--generate-key', '--name', 'explicit',
                                         '--keyfile', explicit_path)

      expect(status.exitstatus).to eq(0)
      expect(File.exist?(explicit_path)).to be(true)
    end
  end

  describe '--list-keys' do
    before do
      run_cli('--generate-key', '--name', 'list-test')
    end

    it 'lists keys with table header and entry' do
      stdout, _stderr, status = run_cli('--list-keys')

      expect(status.exitstatus).to eq(0)
      expect(stdout).to include('NAME')
      expect(stdout).to include('list-test')
    end

    it 'shows active status for enabled key' do
      stdout, _stderr, _status = run_cli('--list-keys')
      expect(stdout).to include('active')
    end

    it 'shows multiple keys' do
      run_cli('--generate-key', '--name', 'second-key')
      stdout, _stderr, _status = run_cli('--list-keys')

      expect(stdout).to include('list-test')
      expect(stdout).to include('second-key')
    end

    it 'exits 1 when keyfile does not exist' do
      FileUtils.rm_f(keyfile_path)
      _stdout, stderr, status = run_cli('--list-keys')

      expect(status.exitstatus).to eq(1)
      expect(stderr).to include('No keyfile found')
    end

    it 'reads keyfile from config-specified path, not CWD' do
      nested = File.join(tmpdir, 'other', 'dir')
      FileUtils.mkdir_p(nested)

      stdout, _stderr, status = Open3.capture3(
        { 'OPENVOX_MCP_CONFIG' => config_path },
        RbConfig.ruby, bin_path, '--list-keys',
        chdir: nested
      )

      expect(status.exitstatus).to eq(0)
      expect(stdout).to include('list-test')
    end
  end

  describe '--revoke-key' do
    before do
      run_cli('--generate-key', '--name', 'keep-active')
      run_cli('--generate-key', '--name', 'to-revoke')
    end

    it 'revokes a key by name' do
      _stdout, stderr, status = run_cli('--revoke-key', '--name', 'to-revoke')

      expect(status.exitstatus).to eq(0)
      expect(stderr).to include("Key 'to-revoke' revoked")
    end

    it 'shows revoked status in key listing after revocation' do
      run_cli('--revoke-key', '--name', 'to-revoke')
      stdout, _stderr, _status = run_cli('--list-keys')

      expect(stdout).to include('revoked')
      expect(stdout).to include('keep-active')
    end

    it 'exits 1 when revoking nonexistent key' do
      _stdout, stderr, status = run_cli('--revoke-key', '--name', 'nonexistent')

      expect(status.exitstatus).to eq(1)
      expect(stderr).to include('Key not found')
    end

    it 'resolves keyfile from config, not CWD' do
      nested = File.join(tmpdir, 'revoke', 'test')
      FileUtils.mkdir_p(nested)

      _stdout, stderr, status = Open3.capture3(
        { 'OPENVOX_MCP_CONFIG' => config_path },
        RbConfig.ruby, bin_path, '--revoke-key', '--name', 'to-revoke',
        chdir: nested
      )

      expect(status.exitstatus).to eq(0)
      expect(stderr).to include("Key 'to-revoke' revoked")
    end
  end

  describe '--rotate-key' do
    before do
      run_cli('--generate-key', '--name', 'rotate-me')
    end

    it 'rotates a key: revokes old and generates new' do
      stdout, stderr, status = run_cli('--rotate-key', '--name', 'rotate-me')

      expect(status.exitstatus).to eq(0)
      expect(stdout.strip).to start_with('ovmcp_')
      expect(stderr).to include("Key 'rotate-me' rotated")
    end

    it 'persists both revoked and active entries after rotation' do
      run_cli('--rotate-key', '--name', 'rotate-me')

      data = YAML.safe_load_file(keyfile_path)
      keys = data['keys'].select { |k| k['name'] == 'rotate-me' }
      expect(keys.length).to eq(2)
      expect(keys.count { |k| k['enabled'] == false }).to eq(1)
    end

    it 'exits 1 when rotating nonexistent key' do
      _stdout, stderr, status = run_cli('--rotate-key', '--name', 'nonexistent')

      expect(status.exitstatus).to eq(1)
      expect(stderr).to include('Key not found')
    end

    it 'resolves keyfile from config, not CWD' do
      nested = File.join(tmpdir, 'rotate', 'test')
      FileUtils.mkdir_p(nested)

      stdout, _stderr, status = Open3.capture3(
        { 'OPENVOX_MCP_CONFIG' => config_path },
        RbConfig.ruby, bin_path, '--rotate-key', '--name', 'rotate-me',
        chdir: nested
      )

      expect(status.exitstatus).to eq(0)
      expect(stdout.strip).to start_with('ovmcp_')
    end
  end

  describe '--help' do
    it 'shows help text and exits 0' do
      stdout, _stderr, status = run_cli('--help')

      expect(status.exitstatus).to eq(0)
      expect(stdout).to include('--generate-key')
      expect(stdout).to include('--list-keys')
      expect(stdout).to include('--revoke-key')
    end
  end

  describe '--config flag' do
    it 'loads keyfile path from --config flag' do
      alt_keyfile = File.join(tmpdir, 'alt-keys.yml')
      alt_config = File.join(tmpdir, 'alt-config.yml')
      config_data = { 'http' => { 'authentication' => { 'keyfile_path' => alt_keyfile } } }
      File.write(alt_config, YAML.dump(config_data))

      _stdout, _stderr, status = Open3.capture3(
        {}, RbConfig.ruby, bin_path,
        '--config', alt_config, '--generate-key', '--name', 'config-flag-test',
        chdir: tmpdir
      )

      expect(status.exitstatus).to eq(0)
      expect(File.exist?(alt_keyfile)).to be(true)
    end
  end

  describe 'full lifecycle' do
    it 'generates a key' do
      stdout, _stderr, status = run_cli('--generate-key', '--name', 'lifecycle')
      expect(status.exitstatus).to eq(0)
      expect(stdout.strip).to start_with('ovmcp_')
    end

    it 'lists the generated key as active' do
      run_cli('--generate-key', '--name', 'lifecycle')
      stdout, _stderr, _status = run_cli('--list-keys')

      expect(stdout).to include('lifecycle')
      expect(stdout).to include('active')
    end

    it 'rotates a key producing a different plaintext' do
      first_stdout, _stderr, _status = run_cli('--generate-key', '--name', 'lifecycle')
      second_stdout, _stderr, status = run_cli('--rotate-key', '--name', 'lifecycle')

      expect(status.exitstatus).to eq(0)
      expect(second_stdout.strip).not_to eq(first_stdout.strip)
    end

    it 'revokes a key after rotation' do
      run_cli('--generate-key', '--name', 'lifecycle')
      run_cli('--rotate-key', '--name', 'lifecycle')
      # Keep one active so revoke doesn't fail
      run_cli('--generate-key', '--name', 'backup')

      _stdout, stderr, status = run_cli('--revoke-key', '--name', 'lifecycle')
      expect(status.exitstatus).to eq(0)
      expect(stderr).to include("Key 'lifecycle' revoked")
    end
  end
end
