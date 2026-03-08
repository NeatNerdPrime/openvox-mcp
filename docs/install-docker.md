# Install via Docker / Podman

**SPDX-License-Identifier**: GPL-3.0-only

For users who want minimal setup. The container image bundles Ruby and all
dependencies — no Ruby installation required on the host.

## Prerequisites

- Docker or Podman

## Steps

### 1. Build the Image

```bash
git clone https://github.com/OpenVoxProject/openvox-mcp.git
cd openvox-mcp
docker build -t openvox-mcp .
```

> **Note**: A pre-built image will be published to GHCR in a future release.
> For now, build locally from the Dockerfile.

### 2. Generate an API Key

```bash
docker run --rm openvox-mcp --generate-key --name my-client
```

Save the printed key (starts with `ovmcp_`).

### 3. Start the Server

```bash
docker run -d \
  --name openvox-mcp \
  -p 9393:9393 \
  -e OPENVOX_MCP_API_KEY=ovmcp_your_key_here \
  openvox-mcp
```

The server binds to `0.0.0.0:9393` inside the container (the `--allow-remote`
flag is set automatically by the entrypoint).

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

### 5. Verify

```bash
curl -X POST http://localhost:9393 \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ovmcp_your_key_here" \
  -d '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{}}'
```

## stdio Mode

For local development with a containerized server:

```bash
docker run -i --rm openvox-mcp stdio
```

Configure your MCP client:

```json
{
  "mcpServers": {
    "openvox-mcp": {
      "command": "docker",
      "args": ["run", "-i", "--rm", "openvox-mcp", "stdio", "--plugin", "puppet"]
    }
  }
}
```

## Multi-Key Mode with Persistent Keyfile

For production deployments, mount a volume for the keyfile:

```bash
# Create a local directory for keys
mkdir -p ./keys

# Generate a key (writes to mounted volume)
docker run --rm \
  -v ./keys:/app/keys \
  openvox-mcp \
  --generate-key --name claude-code --keyfile /app/keys/openvox-mcp-keys.yml

# Start with keyfile
docker run -d \
  --name openvox-mcp \
  -p 9393:9393 \
  -v ./keys:/app/keys:ro \
  openvox-mcp
```

## Podman

Replace `docker` with `podman` in all commands above. The Dockerfile is
compatible with both runtimes.

```bash
podman build -t openvox-mcp .
podman run -d --name openvox-mcp -p 9393:9393 \
  -e OPENVOX_MCP_API_KEY=ovmcp_... openvox-mcp
```

## Docker Compose

```yaml
# docker-compose.yml
services:
  openvox-mcp:
    build: .
    ports:
      - "9393:9393"
    environment:
      - OPENVOX_MCP_API_KEY=ovmcp_your_key_here
    restart: unless-stopped
```

```bash
docker compose up -d
```

## Logs

```bash
docker logs -f openvox-mcp
```

## Updating

```bash
git pull
docker build -t openvox-mcp .
docker stop openvox-mcp && docker rm openvox-mcp
# Re-run with the same docker run command
```
