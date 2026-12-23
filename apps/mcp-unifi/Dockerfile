# syntax=docker/dockerfile:1.29.0@sha256:572cebbc2b15e6f84c077742952674889cb63cd5e9b80abdffcbe587b6f19183
# unifi-network-mcp: the network server from sirkirby's unifi-mcp monorepo,
# built from source at the release tag's commit. Mirrors upstream's
# apps/network/Dockerfile (same Python, workdir, port, command and workspace
# subset), but multi-stage, so uv isn't in the final image, and non-root.
# Upstream tags are per app (network/vX.Y.Z); the image tag is X.Y.Z.

# renovate: datasource=github-tags depName=sirkirby/unifi-network-mcp versioning=regex:^network/v(?<major>\d+)\.(?<minor>\d+)\.(?<patch>\d+)$
ARG VERSION=network/v0.32.10
ARG DIGEST=41a141afb914f7eac2e58c5d56a845db8fa18918

FROM ghcr.io/astral-sh/uv:0.14.0@sha256:63f073253f2826c7776cfd6072c08003422c4ada0ed87c7edc734ad2358f2c7f AS uv

FROM docker.io/library/python:3.14.8-slim@sha256:fbecd461fc72d21b2143c6eaba25143738079154a6d0ea3da3aec724f50eed4a AS build
ARG VERSION
ARG DIGEST
COPY --from=uv /uv /usr/local/bin/uv
ADD https://github.com/sirkirby/unifi-network-mcp.git#${DIGEST} /src
WORKDIR /app
# The same slice of the uv workspace upstream builds: the network app and the
# two packages it depends on.
RUN cp /src/pyproject.toml /src/uv.lock ./ \
 && mkdir -p apps packages \
 && cp -r /src/apps/network apps/network \
 && cp -r /src/packages/unifi-core /src/packages/unifi-mcp-shared packages/
ENV UV_COMPILE_BYTECODE=1 \
    UV_LINK_MODE=copy \
    UV_PYTHON_DOWNLOADS=never \
    UV_PYTHON=/usr/local/bin/python3
# hatch-vcs needs a version without .git; --no-editable so the venv doesn't
# point back at /app/apps and /app/packages.
RUN v="${VERSION##*/}" \
 && SETUPTOOLS_SCM_PRETEND_VERSION="${v#v}" \
    uv sync --frozen --no-dev --no-editable --package unifi-network-mcp

FROM docker.io/library/python:3.14.8-slim@sha256:fbecd461fc72d21b2143c6eaba25143738079154a6d0ea3da3aec724f50eed4a
LABEL org.opencontainers.image.description="UniFi Network MCP server, built from source"
WORKDIR /app
COPY --from=build /app/.venv /app/.venv
ENV PATH="/app/.venv/bin:${PATH}" \
    HOME=/tmp
USER 65532:65532
EXPOSE 3000
CMD ["unifi-network-mcp"]
