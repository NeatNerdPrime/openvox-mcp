# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors

# OpenVox MCP Server Container
#
# Build:
#   docker build -t openvox-mcp .
#
# Run (HTTP server):
#   docker run -p 8080:8080 openvox-mcp
#
# Run (stdio mode):
#   docker run -i openvox-mcp stdio

FROM ruby:3.2-slim AS builder

WORKDIR /app

# Install build dependencies
RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential \
    git \
    && rm -rf /var/lib/apt/lists/*

# Copy gemspec and Gemfile
COPY Gemfile Gemfile.lock openvox-mcp.gemspec ./
COPY lib/openvox_mcp/version.rb lib/openvox_mcp/

# Install dependencies
RUN bundle config set --local deployment true && \
    bundle config set --local without 'development test' && \
    bundle install

# Copy application code
COPY . .

# Build the gem
RUN gem build openvox-mcp.gemspec

# Runtime image
FROM ruby:3.2-slim

LABEL org.opencontainers.image.source="https://github.com/OpenVoxProject/openvox-mcp"
LABEL org.opencontainers.image.description="OpenVox MCP Server"
LABEL org.opencontainers.image.licenses="GPL-3.0-only"

WORKDIR /app

# Install runtime dependencies only
RUN apt-get update && apt-get install -y --no-install-recommends \
    && rm -rf /var/lib/apt/lists/*

# Copy built gem and dependencies from builder
COPY --from=builder /app/vendor /app/vendor
COPY --from=builder /app/*.gem /app/
COPY --from=builder /usr/local/bundle /usr/local/bundle

# Copy application code
COPY --from=builder /app/lib /app/lib
COPY --from=builder /app/bin /app/bin

# Install the gem
RUN gem install --local /app/*.gem

# Create non-root user
RUN useradd -m -s /bin/bash openvox && \
    chown -R openvox:openvox /app

USER openvox

# Default to HTTP server mode
ENV MCP_TRANSPORT=http
ENV MCP_PORT=8080
ENV MCP_LOG_LEVEL=minimal

EXPOSE 8080

# Entrypoint script
COPY --chown=openvox:openvox <<'EOF' /app/entrypoint.sh
#!/bin/bash
set -e

case "${1:-server}" in
  server|http)
    exec ruby /app/bin/openvox-mcp-server
    ;;
  stdio)
    exec ruby /app/bin/openvox-mcp-stdio
    ;;
  *)
    exec "$@"
    ;;
esac
EOF

RUN chmod +x /app/entrypoint.sh

ENTRYPOINT ["/app/entrypoint.sh"]
CMD ["server"]
