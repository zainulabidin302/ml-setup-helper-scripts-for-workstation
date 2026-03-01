#!/usr/bin/env bash
# Set up Cloudflare Tunnel for HTTPS access to JupyterLab
# Run as: bash setup-tunnel.sh
# Prerequisites: cloudflared installed, CF_TUNNEL_TOKEN in environment
set -euo pipefail

TUNNEL_NAME="${TUNNEL_NAME:-gpu-jupyter}"
LOCAL_PORT="${JUPYTER_PORT:-8888}"

# Check cloudflared
if ! command -v cloudflared &>/dev/null; then
  echo ">>> Installing cloudflared"
  curl -L "https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-amd64.deb" -o cloudflared.deb
  sudo dpkg -i cloudflared.deb
  rm cloudflared.deb
fi

cloudflared --version

echo ""
echo ">>> To create a new tunnel:"
echo "    cloudflared tunnel login"
echo "    cloudflared tunnel create ${TUNNEL_NAME}"
echo "    cloudflared tunnel route dns ${TUNNEL_NAME} gpu.yourdomain.com"
echo ""
echo ">>> Or use a token-based tunnel (recommended):"
echo "    export CF_TUNNEL_TOKEN=<your-token>"
echo "    cloudflared tunnel --no-autoupdate run --token \$CF_TUNNEL_TOKEN"
echo ""
echo ">>> For quick testing (no domain needed):"
echo "    cloudflared tunnel --url http://localhost:${LOCAL_PORT}"
echo ""

# If token provided, create systemd service
if [[ -n "${CF_TUNNEL_TOKEN:-}" ]]; then
  echo ">>> Setting up systemd service with provided token"
  sudo cloudflared service install "$CF_TUNNEL_TOKEN"
  sudo systemctl enable cloudflared
  sudo systemctl start cloudflared
  echo ">>> Cloudflare tunnel service started"
fi
