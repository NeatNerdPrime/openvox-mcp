# Install from Source

**SPDX-License-Identifier**: GPL-3.0-only

For developers working on the MCP server itself, or users comfortable setting
up Ruby environments manually.

## Prerequisites

- Git
- Ruby >= 3.3.10 (via rbenv, rvm, or system package)
- Bundler (`gem install bundler`)

## Steps

### 1. Clone the Repository

```bash
git clone https://github.com/OpenVoxProject/openvox-mcp.git
cd openvox-mcp
```

### 2. Install Dependencies

```bash
bundle install
```

### 3a. Run in stdio Mode (Development)

No authentication needed. The MCP client launches the server:

```bash
bin/openvox-mcp-stdio
```

Configure your MCP client (`.mcp.json` in project root):

```json
{
  "mcpServers": {
    "openvox-mcp": {
      "command": "/absolute/path/to/openvox-mcp/bin/openvox-mcp-stdio",
      "args": ["--plugin", "puppet"]
    }
  }
}
```

### 3b. Run in HTTP Mode (Shared)

```bash
# Generate the first API key
bin/openvox-mcp-server --generate-key --name my-client
# Save the printed key!

# Start the server
bin/openvox-mcp-server
```

Configure your MCP client with the key:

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

### 4. Install Plugins (Optional)

```bash
gem install openvox-mcp-puppet
bin/openvox-mcp-stdio --plugin puppet
```

## Running Tests

```bash
bundle exec rspec          # Test suite
bundle exec rubocop        # Linter
bundle exec reek lib       # Code smells
```

## Updating

```bash
git pull
bundle install
```

## systemd Service (Optional)

To run the HTTP server as a systemd service from a source checkout, see
[deployment.md](deployment.md) for user creation and unit file setup. You will
need to adjust the paths in `dist/openvox-mcp.service` to match your checkout
location and Ruby binary path.
