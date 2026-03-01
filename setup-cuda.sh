#!/usr/bin/env bash
# Install CUDA Toolkit 12.8 on Ubuntu 24.04
# Driver 580 supports CUDA up to 13.0 — toolkit 12.8 gives us stable PyTorch support
# Run as: sudo bash setup-cuda.sh
set -euo pipefail

CUDA_VERSION="12-8"
ARCH="x86_64"

# Auto-detect Ubuntu codename (e.g. "24.04" → "ubuntu2404")
UBUNTU_CODENAME="ubuntu$(. /etc/os-release && echo "${VERSION_ID/./}")"

echo ">>> Installing CUDA Toolkit ${CUDA_VERSION} on ${UBUNTU_CODENAME}"

# Add CUDA keyring
wget -q "https://developer.download.nvidia.com/compute/cuda/repos/${UBUNTU_CODENAME}/${ARCH}/cuda-keyring_1.1-1_all.deb"
dpkg -i cuda-keyring_1.1-1_all.deb
rm cuda-keyring_1.1-1_all.deb

apt-get update -q
apt-get install -y "cuda-toolkit-${CUDA_VERSION}"

# Set up PATH and LD_LIBRARY_PATH
PROFILE_FILE="/etc/profile.d/cuda.sh"
cat > "$PROFILE_FILE" <<'EOF'
export PATH=/usr/local/cuda/bin:$PATH
export LD_LIBRARY_PATH=/usr/local/cuda/lib64:${LD_LIBRARY_PATH:-}
export CUDA_HOME=/usr/local/cuda
EOF

chmod +x "$PROFILE_FILE"
echo ">>> CUDA profile written to ${PROFILE_FILE}"

# Verify
source "$PROFILE_FILE"
nvcc --version && echo ">>> CUDA Toolkit installed successfully"
