# syntax=docker/dockerfile:1.29.0@sha256:572cebbc2b15e6f84c077742952674889cb63cd5e9b80abdffcbe587b6f19183
# mcp-duckdb: motherduckdb/mcp-server-motherduck (DuckDB MCP over Streamable
# HTTP), built from source at the release tag's commit, multi-stage and
# non-root, with the httpfs, postgres and ducklake extensions baked in.
#
# Baked because a locked-down deployment (enable_external_access=false,
# lock_configuration=true in --init-sql) can't download extensions at
# runtime: --init-sql should start with
#   SET extension_directory = '/opt/duckdb/extensions';
#   LOAD httpfs; LOAD postgres; LOAD ducklake;
# The extensions are built for the duckdb version this release pins.

# renovate: datasource=github-tags depName=motherduckdb/mcp-server-motherduck
ARG VERSION=v1.1.1
ARG DIGEST=181ad176d09993b10d6aa6073810a30fe12623db

FROM ghcr.io/astral-sh/uv:0.12.17@sha256:10787c682e4184e4f290de1171fd4703dc63de99221f10fe1c99002ce7fa9acc AS uv

FROM docker.io/library/python:3.14.8-slim@sha256:fbecd461fc72d21b2143c6eaba25143738079154a6d0ea3da3aec724f50eed4a AS build
ARG DIGEST
COPY --from=uv /uv /usr/local/bin/uv
ADD https://github.com/motherduckdb/mcp-server-motherduck.git#${DIGEST} /src
WORKDIR /app
RUN cp /src/pyproject.toml /src/uv.lock /src/README.md ./ && cp -r /src/src ./src
ENV UV_COMPILE_BYTECODE=1 \
    UV_LINK_MODE=copy \
    UV_PYTHON_DOWNLOADS=never \
    UV_PYTHON=/usr/local/bin/python3
RUN uv sync --frozen --no-dev --no-editable
# Signed core extensions for the pinned duckdb, so nothing is fetched at runtime.
RUN /app/.venv/bin/python -c "import duckdb; \
c = duckdb.connect(config={'extension_directory': '/opt/duckdb/extensions'}); \
[c.install_extension(e) for e in ('httpfs', 'postgres', 'ducklake')]; \
[c.load_extension(e) for e in ('httpfs', 'postgres', 'ducklake')]; \
print(c.execute(\"select extension_name, extension_version from duckdb_extensions() where installed\").fetchall())"

FROM docker.io/library/python:3.14.8-slim@sha256:fbecd461fc72d21b2143c6eaba25143738079154a6d0ea3da3aec724f50eed4a
LABEL org.opencontainers.image.description="DuckDB MCP server (mcp-server-motherduck), built from source, with httpfs, postgres and ducklake extensions baked in"
WORKDIR /app
COPY --from=build /app/.venv /app/.venv
COPY --from=build /opt/duckdb /opt/duckdb
ENV PATH="/app/.venv/bin:${PATH}" \
    HOME=/tmp \
    MCP_HOST=0.0.0.0 \
    MCP_PORT=8000
USER 65532:65532
EXPOSE 8000
ENTRYPOINT ["mcp-server-motherduck"]
CMD ["--transport", "http", "--db-path", ":memory:", "--read-write"]
