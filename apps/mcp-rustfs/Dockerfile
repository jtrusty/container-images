# syntax=docker/dockerfile:1.27.1@sha256:4edf897a3ffa55b89f906fc8cc78afdb3f1834cc9c7083565e611a8a7d5fe99e
# RustFS MCP server (rustfs/mcp), which speaks MCP on stdio only, served over
# Streamable HTTP at :8080/mcp by supergateway. The binary is copied from
# upstream's image, pinned by digest; nothing is built from source.
#
# Configure it with environment variables, which rustfs-mcp reads itself, so
# the gateway's command never changes:
#   AWS_ACCESS_KEY_ID, AWS_SECRET_ACCESS_KEY, AWS_SESSION_TOKEN, AWS_REGION,
#   AWS_ENDPOINT_URL, RUSTFS_MCP_READ_ONLY=true, RUSTFS_MCP_ENABLE_ADMIN=true,
#   RUSTFS_MCP_DENIED_TOOLS=a,b, RUSTFS_MCP_ALLOWED_BUCKETS=a,b, RUST_LOG.
# supergateway passes its environment to each rustfs-mcp it starts. rustfs-mcp
# logs the access key masked and never the secret or session token.
#
# Run with RUSTFS_MCP_READ_ONLY=true, or deny presigned_url,presigned_post:
# with temporary credentials, presign output carries the session token.

# renovate: datasource=docker depName=docker.io/rustfs/mcp
ARG VERSION=0.9.6
ARG DIGEST=sha256:d315229d2a019016a46a541ad69f8df751b2b35c5d01220f34c3681e41a0daee

FROM docker.io/rustfs/mcp:${VERSION}@${DIGEST} AS upstream

# supergateway is pinned in its own lockfile rather than fetched at start.
# 4.x exits when an attached stdin closes. A container started without stdin
# (Kubernetes' default) gets /dev/null, which never closes; a pod must not set
# `stdin: true`.
FROM docker.io/oven/bun:1.4.2-slim@sha256:cb3bbbb08e13a4a2ff400f24c7a2a1d5efa83f6ef8544d52d95a519631e2fc61 AS supergateway
COPY supergateway/package.json supergateway/bun.lock /opt/supergateway/
RUN cd /opt/supergateway && bun install --frozen-lockfile --production

FROM docker.io/library/debian:13.8-slim@sha256:8aa5a7bf5a1955bddbe7d74fcdd0b91ab30e74362a8b73af672b0481b35b44a0 AS tini
RUN apt-get update \
 && apt-get install -y --no-install-recommends tini \
 && rm -rf /var/lib/apt/lists/*

# Distroless Node: glibc for upstream's binary, CA certificates for the
# endpoint's TLS, no shell. The gateway starts rustfs-mcp from a config file's
# command + args, which needs no shell (`--stdio` would run one).
FROM gcr.io/distroless/nodejs24-debian13:nonroot@sha256:5fdb66b60fd1637afb585b529db7d4a3c58df77d6deecae93e6fb918844497fe
LABEL org.opencontainers.image.description="RustFS MCP server (rustfs/mcp), served as an MCP server over HTTP by supergateway"
# tini: PID 1 that reaps the rustfs-mcp processes supergateway leaves behind.
COPY --from=tini /usr/bin/tini-static /usr/bin/tini
COPY --from=upstream /app/rustfs-mcp /usr/local/bin/rustfs-mcp
COPY --from=supergateway /opt/supergateway /opt/supergateway
COPY supergateway/servers.json /etc/supergateway/servers.json
# NO_COLOR: plain rustfs-mcp log lines, without terminal colour codes.
ENV HOME=/tmp \
    NO_COLOR=1
USER 65532:65532
EXPOSE 8080
ENTRYPOINT ["/usr/bin/tini", "--"]
# servers.json: one rustfs-mcp per MCP session (--stateful), reaped after
# 10 minutes idle; Streamable HTTP at /mcp, health at /healthz, port 8080.
# The stateless default would start one per request and never reap them.
# Logging is off ("logLevel": "none"): at info, supergateway logs every MCP
# message, tool results included. That also silences rustfs-mcp's own stderr.
# To debug, append `--logLevel info` to this command or mount another config.
CMD ["/nodejs/bin/node", "/opt/supergateway/node_modules/supergateway/dist/index.js", "--config", "/etc/supergateway/servers.json"]
