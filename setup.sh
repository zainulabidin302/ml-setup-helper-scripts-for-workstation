#!/usr/bin/env bash
# Guided setup orchestrator for ML workstations
# Run as: bash setup.sh
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

header() { echo ""; echo "======================================"; echo "  $1"; echo "======================================"; }
ask()    { read -rp "  -> $1 [y/N] " ans; [[ "${ans,,}" == "y" ]]; }

header "ML Workstation Setup"
echo "  This script will guide you through setting up a GPU ML workstation."
echo "  Each step is optional — skip anything you don't need."
echo ""
echo "  GPU type detected:"
nvidia-smi --query-gpu=name --format=csv,noheader 2>/dev/null | sed 's/^/    /' || echo "    (nvidia-smi not found — install NVIDIA driver first)"
echo ""

# --- Step 0: Preflight ---
header "Step 0: Pre-flight checks"
echo "  Runs read-only checks to verify Docker, NVIDIA driver, disk space, etc."
if ask "Run preflight checks?"; then
    bash "${SCRIPT_DIR}/preflight.sh"
    echo ""
    ask "Continue with setup?" || { echo "Fix failures above, then re-run."; exit 1; }
fi

# --- Step 1: UV ---
header "Step 1: UV (Python package manager)"
echo "  Installs UV — fast, modern pip/venv replacement."
echo "  Needed for: native JupyterLab, non-Docker PyTorch envs."
if ask "Install UV?"; then
    bash "${SCRIPT_DIR}/setup-uv.sh"
fi

# --- Step 2: NGC Docker (Blackwell / RTX 5000 series) ---
header "Step 2: NGC PyTorch Container (RECOMMENDED for RTX 5000 series)"
echo "  Pulls nvcr.io/nvidia/pytorch:25.01-py3 and launches JupyterLab."
echo "  Best option for Blackwell GPUs (RTX 5060 Ti, 5070, 5080, 5090)."
echo "  Requires: Docker + nvidia-container-toolkit installed."
echo "  NOTE: First pull is ~20GB. Use tmux or a persistent session."
if ask "Set up NGC container (recommended for Blackwell)?"; then
    bash "${SCRIPT_DIR}/setup-ngc.sh"
fi

# --- Step 3: CUDA Toolkit (non-Blackwell) ---
header "Step 3: CUDA Toolkit 12.8 (GTX/RTX 3000/4000 series)"
echo "  Installs CUDA Toolkit natively for non-Docker PyTorch workflows."
echo "  Skip this if you used Step 2 (NGC already bundles CUDA)."
echo "  Requires: sudo, Ubuntu 22.04 or 24.04."
if ask "Install CUDA Toolkit 12.8?"; then
    sudo bash "${SCRIPT_DIR}/setup-cuda.sh"
fi

# --- Step 4: JupyterLab (native) ---
header "Step 4: JupyterLab 4 (native, systemd service)"
echo "  Sets up JupyterLab in a UV venv as a persistent systemd service."
echo "  Skip if you're using the NGC container (JupyterLab runs inside it)."
echo "  Requires: UV installed (Step 1)."
if ask "Install native JupyterLab?"; then
    bash "${SCRIPT_DIR}/setup-jupyter.sh"
fi

# --- Step 5: PyTorch env (native) ---
header "Step 5: PyTorch environment (native, non-Blackwell)"
echo "  Creates a UV venv with PyTorch + transformers + accelerate + peft."
echo "  Skip if you're using the NGC container."
echo "  Requires: UV + CUDA Toolkit (Steps 1 + 3)."
echo "  Override versions: PYTHON_VERSION=3.12 CUDA_WHEEL=cu128 bash setup-pytorch-env.sh"
if ask "Create native PyTorch environment?"; then
    bash "${SCRIPT_DIR}/setup-pytorch-env.sh"
fi

# --- Step 6: Micromamba (optional) ---
header "Step 6: Micromamba (optional conda alternative)"
echo "  Lightweight conda-compatible env manager. Optional — UV covers most needs."
if ask "Install Micromamba?"; then
    bash "${SCRIPT_DIR}/setup-mamba.sh"
fi

# --- Step 7: Cloudflare tunnel ---
header "Step 7: Cloudflare Tunnel (HTTPS access)"
echo "  Installs cloudflared and optionally sets up a persistent tunnel."
echo "  Quick test (no domain needed): cloudflared tunnel --url http://localhost:8888"
if ask "Set up Cloudflare tunnel?"; then
    bash "${SCRIPT_DIR}/setup-tunnel.sh"
fi

header "Setup complete"
echo "  Next steps:"
echo "    - Access JupyterLab: http://localhost:8888 (or via SSH tunnel)"
echo "    - Check GPU in notebook: import torch; print(torch.cuda.is_available())"
echo "    - Cloudflare instant URL: cloudflared tunnel --url http://localhost:8888"
echo ""
