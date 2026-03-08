# Install via Gem

**SPDX-License-Identifier**: GPL-3.0-only

For power users or projects that want to integrate openvox-mcp as a Ruby gem
dependency. Requires a working Ruby environment (rbenv, rvm, or system Ruby).

## Prerequisites

- Ruby >= 3.3.10
- RubyGems

## Steps

### 1. Install the Gem

```bash
gem install openvox-mcp
```

Or add to your project's Gemfile:

```ruby
gem 'openvox-mcp', '~> 0.3'
```

### 2. Install Plugins (Optional)

```bash
gem install openvox-mcp-puppet
```

### 3a. Run in stdio Mode

```bash
openvox-mcp-stdio
```

Configure your MCP client:

```json
{
  "mcpServers": {
    "openvox-mcp": {
      "command": "openvox-mcp-stdio",
      "args": ["--plugin", "puppet"]
    }
  }
}
```

> **Note**: Use the full path to the gem executable if it's not on your PATH.
> Find it with: `gem environment gemdir`/bin/openvox-mcp-stdio

### 3b. Run in HTTP Mode

```bash
# Generate the first API key
openvox-mcp-server --generate-key --name my-client

# Start the server
openvox-mcp-server
```

### 4. Connect a Client

```json
{
  "mcpServers": {
    "openvox-mcp": {
      "type": "http",
      "url": "http://localhost:9393",
      "headers": {
        "Authorization": "Bearer ovmcp_your_key_here"
      }
    }
  }
}
```

## Ruby Environment Responsibility

When installing via gem, **you are responsible for your Ruby environment**.
The gem does not ship an embedded Ruby. Ensure your Ruby version manager
(rbenv, rvm, etc.) is configured correctly and the gem executables are on
your PATH.

Common issues:
- `openvox-mcp-server: command not found` — the gem bin directory is not on PATH.
  Run `gem environment` and add the `EXECUTABLE DIRECTORY` to your PATH.
- `LoadError` for gems — ensure `bundle exec` or the correct GEM_HOME is set.

## Updating

```bash
gem update openvox-mcp
```

## systemd Service

When installed as a gem, the executable paths differ from source installs.
Adjust the systemd unit file:

```ini
ExecStart=/path/to/ruby /path/to/gem/bin/openvox-mcp-server --port 9393
```

Find the gem executable with:
```bash
gem which openvox_mcp
# → /home/user/.rbenv/versions/3.3.10/lib/ruby/gems/3.3.0/gems/openvox-mcp-0.3.0/lib/openvox_mcp.rb
# The bin is at: .../gems/openvox-mcp-0.3.0/bin/openvox-mcp-server
```

See [deployment.md](deployment.md) for the full systemd setup guide.
