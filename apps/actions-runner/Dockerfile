# syntax=docker/dockerfile:1.29.0@sha256:572cebbc2b15e6f84c077742952674889cb63cd5e9b80abdffcbe587b6f19183
# Actions Runner Controller runner image. The upstream image is minimal; this
# adds a CI toolchain so jobs don't download it on every run:
# - Node 24 with npm, and corepack enabled (pnpm/yarn shims, a pinned pnpm
#   pre-downloaded), for JavaScript/TypeScript jobs
# - uv, with a managed CPython 3.10 (exact patch pinned) preinstalled
# - Go, with gcc and the C library headers that cgo and `go test -race` need
# - kubectl, checksum-verified
# - the system libraries Playwright's Chromium needs, so browser tests can
#   run on self-hosted runners. Chromium itself is still downloaded per job
#   (`playwright install chromium`), so the image doesn't have to track each
#   project's Playwright version.
# git comes with the upstream image.

# renovate: datasource=docker depName=ghcr.io/actions/actions-runner
ARG VERSION=2.339.1
ARG DIGEST=sha256:c42d2486c3e48af611257202bf1616cceaa916d5b56d5a1c84a5a138d206e84f

FROM docker.io/library/node:24.24.0-bookworm-slim@sha256:57701ab7c5e907b8a28c043c4ae5dad66156fc2016bc05602f07d688cf2c0202 AS node
FROM docker.io/library/golang:1.27.5-bookworm@sha256:d545147393d9f53226bb60624f0f53a6173493c9d3eb456ec800e15b9152036e AS go
FROM ghcr.io/astral-sh/uv:0.14.0@sha256:63f073253f2826c7776cfd6072c08003422c4ada0ed87c7edc734ad2358f2c7f AS uv

FROM ghcr.io/actions/actions-runner:${VERSION}@${DIGEST}
LABEL org.opencontainers.image.description="Actions Runner Controller runner with Node, uv/Python, Go, gcc, kubectl and Playwright's Chromium libraries"

# renovate: datasource=npm depName=playwright
ARG PLAYWRIGHT_VERSION=1.66.1
# renovate: datasource=github-releases depName=kubernetes/kubernetes
ARG KUBECTL_VERSION=v1.38.0
ARG KUBECTL_SHA256=65691ff77eb6fa44c908b77a1082c9f092c3b9733b5cefabec0d1104890e21a8
# Exact patch, so a rebuild can't silently change the interpreter.
# renovate: datasource=python-version depName=python
ARG PYTHON_VERSION=3.10.22

USER root

# Node: the binary and its bundled npm/corepack, not the rest of the node image.
# `corepack enable` runs here because its pnpm/yarn shims go in root-owned
# /usr/local/bin; a job running it as the runner user can't write there.
COPY --from=node /usr/local/bin/node /usr/local/bin/node
COPY --from=node /usr/local/lib/node_modules /usr/local/lib/node_modules
COPY --from=node /usr/local/include/node /usr/local/include/node
RUN ln -s ../lib/node_modules/npm/bin/npm-cli.js /usr/local/bin/npm \
 && ln -s ../lib/node_modules/npm/bin/npx-cli.js /usr/local/bin/npx \
 && ln -s ../lib/node_modules/corepack/dist/corepack.js /usr/local/bin/corepack \
 && node --version && npm --version \
 && corepack enable
# Jobs never stop for corepack's "download this package manager?" prompt.
ENV COREPACK_ENABLE_DOWNLOAD_PROMPT=0

# Go toolchain. GOTOOLCHAIN=auto (the default) still fetches a newer toolchain
# if a go.mod asks for one.
COPY --from=go /usr/local/go /usr/local/go
ENV PATH=/usr/local/go/bin:${PATH}

# uv, plus a managed Python in a shared, world-readable location so `uv sync`
# finds it without a download.
COPY --from=uv /uv /uvx /usr/local/bin/
ENV UV_PYTHON_INSTALL_DIR=/opt/uv/python
RUN uv python install "${PYTHON_VERSION}" \
 && chmod -R a+rX /opt/uv \
 && uv python list --only-installed

# kubectl
RUN curl -fsSLo /usr/local/bin/kubectl "https://dl.k8s.io/release/${KUBECTL_VERSION}/bin/linux/amd64/kubectl" \
 && echo "${KUBECTL_SHA256}  /usr/local/bin/kubectl" | sha256sum -c - \
 && chmod 0755 /usr/local/bin/kubectl \
 && kubectl version --client

# Playwright's Chromium system libraries, installed with the Node above, plus
# libatomic, which prebuilt Node-ecosystem binaries (e.g. pnpm's standalone
# build) link against, and the C compiler for Go's race detector.
RUN npm_config_cache=/tmp/npm npx --yes "playwright@${PLAYWRIGHT_VERSION}" install-deps chromium \
 && apt-get install -y --no-install-recommends libatomic1 gcc libc6-dev \
 && rm -rf /var/lib/apt/lists/* /tmp/npm

USER runner
# Pre-download pnpm into the runner user's corepack cache, so a project that
# pins this version in `packageManager` starts without a download.
# renovate: datasource=npm depName=pnpm
ARG PNPM_VERSION=12.30.1
RUN corepack install --global "pnpm@${PNPM_VERSION}" && pnpm --version
# Everything must work for the unprivileged runner user, not just root.
RUN node --version && go version && gcc --version && git --version && kubectl version --client \
 && uv python find "${PYTHON_VERSION}"
