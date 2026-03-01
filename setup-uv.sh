#!/usr/bin/env bash
# Install UV — fast Python package manager (Astral)
# Run as: bash setup-uv.sh  (no sudo needed, installs to ~/.local/bin)
set -euo pipefail

echo ">>> Installing UV"
curl -LsSf https://astral.sh/uv/install.sh | sh

# Add to PATH for current session
export PATH="$HOME/.local/bin:$PATH"

# Add to bashrc if not already there
if ! grep -q 'uv' ~/.bashrc; then
  echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.bashrc
fi

uv --version && echo ">>> UV installed successfully"
