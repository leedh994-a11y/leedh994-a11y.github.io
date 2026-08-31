#!/usr/bin/env bash
# Deploy latest main (including MCP) to yoursite.asia — run on Alibaba Cloud as root.
# curl -fsSL https://raw.githubusercontent.com/leedh994-a11y/leedh994-a11y.github.io@main/scripts/aliyun-deploy-mcp.sh | bash

set -euo pipefail

BRANCH="${BRANCH:-main}"
SCRIPT_URL="https://raw.githubusercontent.com/leedh994-a11y/leedh994-a11y.github.io@${BRANCH}/scripts/aliyun-restore-tools.sh"

echo "[deploy-mcp] Pulling ${BRANCH} and restarting sitegpt (preserves .env secrets)..."
BRANCH="$BRANCH" bash -c "$(curl -fsSL "$SCRIPT_URL")"

PORT="$(grep -rh 'proxy_pass' /etc/nginx/ 2>/dev/null | grep -oE '[0-9]+$' | head -1 || echo 3456)"
echo "[deploy-mcp] Verify MCP:"
curl -sf "http://127.0.0.1:${PORT}/api/mcp/info" && echo ""
curl -s -o /dev/null -w "public /api/mcp/info => HTTP %{http_code}\n" https://yoursite.asia/api/mcp/info || true
