#!/usr/bin/env bash
# Install Micromamba — lightweight conda-compatible package manager
# Run as: bash setup-mamba.sh
set -euo pipefail

echo ">>> Installing Micromamba"
"${SHELL}" <(curl -L micro.mamba.pm/install.sh)

# Initialize for bash
micromamba shell init --shell bash --root-prefix=~/micromamba

echo ">>> Micromamba installed. Restart shell or run: source ~/.bashrc"
echo ">>> Then create env with: micromamba create -n ml python=3.12"
