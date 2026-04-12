# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

# InSpec tests for the openvox-mcp system package

# Helper: embedded Ruby needs LD_LIBRARY_PATH for libruby.so
RUBY = 'LD_LIBRARY_PATH=/opt/openvox-mcp/ruby/lib /opt/openvox-mcp/ruby/bin/ruby'

# Helper: wrapper script prefix for running CLI commands
CLI = 'openvox-mcp-server'

# --- Core package installed ---

describe package('openvox-mcp') do
  it { should be_installed }
end

# --- System user and group ---

describe user('openvox-mcp') do
  it { should exist }
  its('group') { should eq 'openvox-mcp' }
  its('shell') { should eq '/usr/sbin/nologin' }
end

describe group('openvox-mcp') do
  it { should exist }
end

# --- Embedded Ruby ---

describe command("#{RUBY} --version") do
  its('stdout') { should match(/ruby 3\.3/) }
  its('exit_status') { should eq 0 }
end

describe file('/opt/openvox-mcp/ruby/bin/ruby') do
  it { should exist }
  it { should be_executable }
end

# --- Wrapper scripts ---

describe file('/opt/openvox-mcp/bin/openvox-mcp-server') do
  it { should exist }
  it { should be_executable }
end

describe file('/opt/openvox-mcp/bin/openvox-mcp-stdio') do
  it { should exist }
  it { should be_executable }
end

# Symlinks in /usr/local/bin
describe file('/usr/local/bin/openvox-mcp-server') do
  it { should be_symlink }
  its('link_path') { should eq '/opt/openvox-mcp/bin/openvox-mcp-server' }
end

describe file('/usr/local/bin/openvox-mcp-stdio') do
  it { should be_symlink }
  its('link_path') { should eq '/opt/openvox-mcp/bin/openvox-mcp-stdio' }
end

# Wrapper invocation (--help should work)
describe command("#{CLI} --help") do
  its('exit_status') { should eq 0 }
  its('stdout') { should match(/--generate-key/) }
  its('stdout') { should match(/--list-keys/) }
  its('stdout') { should match(/--revoke-key/) }
  its('stdout') { should match(/--rotate-key/) }
  its('stdout') { should match(/--keyfile/) }
end

# --- Application code ---

describe file('/opt/openvox-mcp/app/lib/openvox_mcp.rb') do
  it { should exist }
end

describe file('/opt/openvox-mcp/app/bin/openvox-mcp-server') do
  it { should exist }
end

# --- Vendored gems ---

describe file('/opt/openvox-mcp/vendor/ruby/3.3.0') do
  it { should be_directory }
end

puma_check = "#{RUBY} -e " \
             '"\'ENV[\"GEM_HOME\"]=\"/opt/openvox-mcp/vendor/ruby/3.3.0\"; ' \
             'require \"puma\"; puts Puma::Const::PUMA_VERSION\'"'
describe command(puma_check) do
  its('exit_status') { should eq 0 }
end

# --- Configuration ---

describe file('/etc/openvox-mcp/openvox-mcp.yml') do
  it { should exist }
  its('content') { should match(/port: 9393/) }
  its('content') { should match(/host: 127\.0\.0\.1/) }
  its('content') { should match(%r{keyfile_path: /opt/openvox-mcp/var/keys/openvox-mcp-keys\.yml}) }
end

# --- systemd unit ---

describe file('/etc/systemd/system/openvox-mcp.service') do
  it { should exist }
  its('content') { should match(%r{ExecStart=/opt/openvox-mcp/bin/openvox-mcp-server}) }
  its('content') { should match(/ExecReload=/) }
end

describe systemd_service('openvox-mcp') do
  it { should be_enabled }
end

# --- Directory ownership ---

describe file('/opt/openvox-mcp/var/tmp') do
  it { should be_directory }
  its('owner') { should eq 'openvox-mcp' }
  its('group') { should eq 'openvox-mcp' }
end

describe file('/opt/openvox-mcp/var/keys') do
  it { should be_directory }
  its('owner') { should eq 'openvox-mcp' }
  its('group') { should eq 'openvox-mcp' }
end

# ================================================================
# CLI Key Management Regression Tests
#
# These tests verify that key management commands work correctly
# in a package-installed environment where:
# - The server runs as the openvox-mcp user
# - Config lives at /etc/openvox-mcp/openvox-mcp.yml
# - Keyfile lives at /opt/openvox-mcp/var/keys/openvox-mcp-keys.yml
# - CWD may be / or any other directory
#
# Background: v0.3.0 had a regression where keyfile_path resolved
# relative to CWD instead of reading from config, causing
# "Permission denied" errors on package installs.
# ================================================================

KEYFILE = '/opt/openvox-mcp/var/keys/openvox-mcp-keys.yml'

# --- --generate-key: create first API key ---

# Generate as the openvox-mcp user (how systemd ExecReload would call it)
describe command("sudo -u openvox-mcp #{CLI} --generate-key --name inspec-test") do
  its('exit_status') { should eq 0 }
  its('stdout') { should match(/^ovmcp_/) }
  its('stderr') { should match(/Key generated for 'inspec-test'/) }
end

# Verify keyfile was created at the config-specified path
describe file(KEYFILE) do
  it { should exist }
end

# Verify keyfile permissions (must be 0400)
describe command("stat -c '%a' #{KEYFILE}") do
  its('stdout') { should match(/400/) }
end

# --- --generate-key: second key appends ---

describe command("sudo -u openvox-mcp #{CLI} --generate-key --name inspec-second") do
  its('exit_status') { should eq 0 }
  its('stdout') { should match(/^ovmcp_/) }
end

# --- --list-keys: shows generated keys ---
# NOTE: Each --list-keys invocation must have a unique command string because
# InSpec caches command results by the full command text. Adding a no-op
# differentiator (STEP=N) prevents stale cached results from prior invocations.

describe command("STEP=1 sudo -u openvox-mcp #{CLI} --list-keys") do
  its('exit_status') { should eq 0 }
  its('stdout') { should match(/NAME/) }
  its('stdout') { should match(/inspec-test/) }
  its('stdout') { should match(/inspec-second/) }
  its('stdout') { should match(/active/) }
end

# --- --generate-key from different CWD ---
# Regression: key should go to config path, not CWD-relative
# NOTE: Use sudo -D to set CWD, not `cd /tmp && sudo`, because InSpec's
# command transport may not preserve shell built-in semantics for `cd`.

describe command("sudo -u openvox-mcp bash -c 'cd /tmp && #{CLI} --generate-key --name cwd-test'") do
  its('exit_status') { should eq 0 }
  its('stderr') { should match(/Key generated/) }
end

# Verify key was NOT created in /tmp
describe file('/tmp/openvox-mcp-keys.yml') do
  it { should_not exist }
end

# Verify key was added to the config-specified keyfile
describe command("STEP=2 sudo -u openvox-mcp #{CLI} --list-keys") do
  its('stdout') { should match(/cwd-test/) }
end

# --- --rotate-key: revoke old, generate new ---

describe command("sudo -u openvox-mcp #{CLI} --rotate-key --name inspec-test") do
  its('exit_status') { should eq 0 }
  its('stdout') { should match(/^ovmcp_/) }
  its('stderr') { should match(/rotated/) }
end

# After rotation: inspec-test should have both revoked and active entries
describe command("STEP=3 sudo -u openvox-mcp #{CLI} --list-keys") do
  its('stdout') { should match(/revoked/) }
  its('stdout') { should match(/active/) }
end

# --- --revoke-key: revoke a key by name ---

describe command("sudo -u openvox-mcp #{CLI} --revoke-key --name inspec-second") do
  its('exit_status') { should eq 0 }
  its('stderr') { should match(/Key 'inspec-second' revoked/) }
end

# --- --revoke-key: error on nonexistent key ---

describe command("sudo -u openvox-mcp #{CLI} --revoke-key --name nonexistent") do
  its('exit_status') { should eq 1 }
  its('stderr') { should match(/Key not found/) }
end

# --- --rotate-key: error on nonexistent key ---

describe command("sudo -u openvox-mcp #{CLI} --rotate-key --name nonexistent") do
  its('exit_status') { should eq 1 }
  its('stderr') { should match(/Key not found/) }
end

# --- Service smoke test (with key authentication) ---

# rubocop:disable Style/FormatStringToken -- curl format string, not Ruby
smoke_cmd = 'sudo systemctl start openvox-mcp && sleep 3 && ' \
            'curl -s -o /dev/null -w "%{http_code}" http://localhost:9393'
# rubocop:enable Style/FormatStringToken
describe command(smoke_cmd) do
  its('stdout') { should match(/401/) }
end

# --- MCP Protocol Verification (stdio transport) ---
# These tests verify the MCP server responds correctly via the stdio
# transport, which doesn't require authentication.

# Initialize handshake
mcp_init = 'echo \'{"jsonrpc":"2.0","id":1,"method":"initialize",' \
           '"params":{"protocolVersion":"2025-03-26","capabilities":{},' \
           '"clientInfo":{"name":"inspec","version":"1.0"}}}\' | ' \
           'timeout 10 openvox-mcp-stdio 2>/dev/null'
describe command(mcp_init) do
  its('exit_status') { should eq 0 }
  its('stdout') { should match(/"serverInfo"/) }
  its('stdout') { should match(/"version":"0\.3\.3"/) }
  its('stdout') { should match(/"protocolVersion"/) }
end

# Tools list
mcp_tools = 'printf \'{"jsonrpc":"2.0","id":1,"method":"initialize",' \
            '"params":{"protocolVersion":"2025-03-26","capabilities":{},' \
            '"clientInfo":{"name":"inspec","version":"1.0"}}}\n' \
            '{"jsonrpc":"2.0","method":"notifications/initialized"}\n' \
            '{"jsonrpc":"2.0","id":2,"method":"tools/list"}\n\' | ' \
            'timeout 10 openvox-mcp-stdio 2>/dev/null'
describe command(mcp_tools) do
  its('exit_status') { should eq 0 }
  its('stdout') { should match(/"validate_commit"/) }
  its('stdout') { should match(/"check_disclosure"/) }
  its('stdout') { should match(/"format_trailer"/) }
  its('stdout') { should match(/"validate_license"/) }
  its('stdout') { should match(/"get_tier"/) }
  its('stdout') { should match(/"get_policy"/) }
  its('stdout') { should match(/"check_file_access"/) }
  its('stdout') { should match(/"record_provenance"/) }
end

# Resources list
mcp_resources = 'printf \'{"jsonrpc":"2.0","id":1,"method":"initialize",' \
                '"params":{"protocolVersion":"2025-03-26","capabilities":{},' \
                '"clientInfo":{"name":"inspec","version":"1.0"}}}\n' \
                '{"jsonrpc":"2.0","method":"notifications/initialized"}\n' \
                '{"jsonrpc":"2.0","id":3,"method":"resources/list"}\n\' | ' \
                'timeout 10 openvox-mcp-stdio 2>/dev/null'
describe command(mcp_resources) do
  its('exit_status') { should eq 0 }
  its('stdout') { should match(%r{openvox://policy/summary}) }
  its('stdout') { should match(%r{openvox://policy/full}) }
  its('stdout') { should match(%r{openvox://policy/licenses}) }
  its('stdout') { should match(%r{openvox://policy/dco}) }
end

# Tool call: validate_license (known-good SPDX ID)
mcp_license = 'printf \'{"jsonrpc":"2.0","id":1,"method":"initialize",' \
              '"params":{"protocolVersion":"2025-03-26","capabilities":{},' \
              '"clientInfo":{"name":"inspec","version":"1.0"}}}\n' \
              '{"jsonrpc":"2.0","method":"notifications/initialized"}\n' \
              '{"jsonrpc":"2.0","id":4,"method":"tools/call",' \
              '"params":{"name":"validate_license","arguments":{"spdx_id":"GPL-3.0-only"}}}\n\' | ' \
              'timeout 10 openvox-mcp-stdio 2>/dev/null'
describe command(mcp_license) do
  its('exit_status') { should eq 0 }
  its('stdout') { should match(/"valid"/) }
end

# --- Plugin package (if installed) ---

if package('openvox-mcp-puppet').installed?
  plugin_check = "#{RUBY} -e " \
                 '"\'ENV[\"GEM_HOME\"]=\"/opt/openvox-mcp/vendor/ruby/3.3.0\"; ' \
                 'require \"openvox_mcp_puppet\"; puts \"ok\"\'"'
  describe command(plugin_check) do
    its('stdout') { should match(/ok/) }
    its('exit_status') { should eq 0 }
  end
end
