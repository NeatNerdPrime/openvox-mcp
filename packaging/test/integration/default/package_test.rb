# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

# InSpec tests for the openvox-mcp system package

# Helper: embedded Ruby needs LD_LIBRARY_PATH for libruby.so
RUBY = 'LD_LIBRARY_PATH=/opt/openvox-mcp/ruby/lib /opt/openvox-mcp/ruby/bin/ruby'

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

# Wrapper invocation (--version or --help should work)
describe command('openvox-mcp-server --help') do
  its('exit_status') { should eq 0 }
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
end

# --- systemd unit ---

describe file('/etc/systemd/system/openvox-mcp.service') do
  it { should exist }
  its('content') { should match(%r{ExecStart=/opt/openvox-mcp/bin/openvox-mcp-server}) }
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

# --- Service smoke test ---

# rubocop:disable Style/FormatStringToken -- curl format string, not Ruby
smoke_cmd = 'sudo systemctl start openvox-mcp && sleep 3 && ' \
            'curl -s -o /dev/null -w "%{http_code}" http://localhost:9393'
# rubocop:enable Style/FormatStringToken
describe command(smoke_cmd) do
  its('stdout') { should match(/401/) }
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
