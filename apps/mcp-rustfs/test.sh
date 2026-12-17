#!/usr/bin/env bash
# The binary must run, then the gateway must answer HTTP. No credentials are
# needed: in stateful mode rustfs-mcp only starts when a session opens.
set -euo pipefail
docker run --rm --read-only --tmpfs /tmp "$1" /usr/local/bin/rustfs-mcp --version
exec "$(dirname "$0")/../../.github/scripts/smoke-http.sh" "$1" 8080
