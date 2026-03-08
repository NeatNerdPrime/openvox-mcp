# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors

# OpenVox MCP Server Container
#
# Build:
#   docker build -t openvox-mcp .
#
# Run (HTTP server — generate key first):
#   docker run -p 9393:9393 openvox-mcp --generate-key --name my-client
#   docker run -p 9393:9393 -e OPENVOX_MCP_API_KEY=ovmcp_... openvox-mcp
#
# Run (stdio mode):
#   docker run -i openvox-mcp stdio
#
# See docs/install-docker.md for full usage instructions.

FROM ruby:3.3-slim AS builder

WORKDIR /app

# Install build dependencies
RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential \
    git \
    && rm -rf /var/lib/apt/lists/*

# Copy gemspec, lockfile, and version (for bundle install)
COPY Gemfile Gemfile.lock openvox-mcp.gemspec ./
COPY lib/openvox_mcp/version.rb lib/openvox_mcp/

# Install dependencies
RUN bundle config set --local deployment true && \
    bundle config set --local without 'development test' && \
    bundle install

# Copy full application
COPY . .

# Runtime image
FROM ruby:3.3-slim

LABEL org.opencontainers.image.source="https://github.com/OpenVoxProject/openvox-mcp"
LABEL org.opencontainers.image.description="OpenVox MCP Server — AI governance for OpenVox/Puppet"
LABEL org.opencontainers.image.licenses="GPL-3.0-only"

WORKDIR /app

# Copy application and dependencies from builder
COPY --from=builder /app/lib /app/lib
COPY --from=builder /app/bin /app/bin
COPY --from=builder /app/conf /app/conf
COPY --from=builder /app/vendor /app/vendor
COPY --from=builder /app/Gemfile /app/Gemfile
COPY --from=builder /app/Gemfile.lock /app/Gemfile.lock
COPY --from=builder /app/openvox-mcp.gemspec /app/openvox-mcp.gemspec
COPY --from=builder /usr/local/bundle /usr/local/bundle

# Create non-root user (system user, no home)
RUN useradd --system --no-create-home --shell /usr/sbin/nologin openvox-mcp && \
    mkdir -p /app/tmp && \
    chown -R openvox-mcp:openvox-mcp /app

USER openvox-mcp

ENV OPENVOX_MCP_PORT=9393

EXPOSE 9393

# Entrypoint handles server vs stdio mode
COPY --chown=openvox-mcp:openvox-mcp <<'EOF' /app/entrypoint.sh
#!/bin/bash
set -e

case "${1:-server}" in
  server|http)
    shift 2>/dev/null || true
    exec ruby /app/bin/openvox-mcp-server --port "${OPENVOX_MCP_PORT:-9393}" \
      --host 0.0.0.0 --allow-remote "$@"
    ;;
  stdio)
    shift
    exec ruby /app/bin/openvox-mcp-stdio "$@"
    ;;
  -*)
    # Flags passed directly — assume server mode
    exec ruby /app/bin/openvox-mcp-server --port "${OPENVOX_MCP_PORT:-9393}" \
      --host 0.0.0.0 --allow-remote "$@"
    ;;
  *)
    exec "$@"
    ;;
esac
EOF

RUN chmod +x /app/entrypoint.sh

ENTRYPOINT ["/app/entrypoint.sh"]
CMD ["server"]
