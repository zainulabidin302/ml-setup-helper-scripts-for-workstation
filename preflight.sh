#!/usr/bin/env bash
# Pre-flight checks before running any setup scripts
# Read-only — does NOT modify the system
# Run as: bash preflight.sh
set -uo pipefail

PASS=0
FAIL=0
WARN=0

pass() { echo "  [PASS] $1"; PASS=$((PASS + 1)); }
fail() { echo "  [FAIL] $1"; FAIL=$((FAIL + 1)); }
warn() { echo "  [WARN] $1"; WARN=$((WARN + 1)); }
section() { echo ""; echo "=== $1 ==="; }

# --- Operating System ---
section "Operating System"
if . /etc/os-release 2>/dev/null && [[ "${ID:-}" == "ubuntu" ]]; then
    pass "Ubuntu detected: ${PRETTY_NAME:-unknown}"
    [[ "${VERSION_ID:-}" == "24.04" ]] \
        && pass "Ubuntu 24.04 (target version)" \
        || warn "Ubuntu ${VERSION_ID:-?} detected (scripts target 24.04)"
else
    fail "Not Ubuntu — scripts assume Ubuntu"
fi

# --- Docker ---
section "Docker"
if command -v docker &>/dev/null; then
    DOCKER_VER=$(docker --version 2>/dev/null | awk '{gsub(/,/,"",$3); print $3}')
    pass "Docker installed: ${DOCKER_VER}"
    if docker info &>/dev/null || sudo docker info &>/dev/null; then
        pass "Docker daemon running"
        # Check group membership (avoids needing sudo for docker)
        if groups 2>/dev/null | grep -qw docker; then
            pass "User in docker group (no sudo needed)"
        else
            warn "User not in docker group — fix: sudo usermod -aG docker \$USER  (then re-login)"
        fi
    else
        fail "Docker daemon not running — fix: sudo systemctl start docker"
    fi
else
    fail "Docker not installed"
fi

# --- NVIDIA Driver ---
section "NVIDIA GPU + Driver"
if command -v nvidia-smi &>/dev/null; then
    DRIVER=$(nvidia-smi --query-gpu=driver_version --format=csv,noheader 2>/dev/null | head -1)
    GPU_COUNT=$(nvidia-smi --query-gpu=name --format=csv,noheader 2>/dev/null | wc -l)
    pass "NVIDIA driver: ${DRIVER}"
    pass "GPUs detected: ${GPU_COUNT}"
    while IFS=',' read -r name mem; do
        echo "        ${name// /} — ${mem// /}"
    done < <(nvidia-smi --query-gpu=name,memory.total --format=csv,noheader 2>/dev/null)
    # Warn on very old drivers (NGC 25.01 requires R570+)
    DRIVER_MAJOR=${DRIVER%%.*}
    if (( DRIVER_MAJOR >= 570 )); then
        pass "Driver ${DRIVER} meets NGC 25.01 minimum (R570+)"
    else
        fail "Driver ${DRIVER} is below R570 — NGC 25.01-py3 requires R570+"
    fi
else
    fail "nvidia-smi not found — NVIDIA driver not installed"
fi

# --- nvidia-container-toolkit ---
section "NVIDIA Container Toolkit"
if dpkg -l nvidia-container-toolkit &>/dev/null 2>&1; then
    NCT_VER=$(dpkg -l nvidia-container-toolkit 2>/dev/null | awk '/nvidia-container-toolkit /{print $3}')
    pass "nvidia-container-toolkit installed: ${NCT_VER}"
else
    fail "nvidia-container-toolkit NOT installed — fix: sudo apt install nvidia-container-toolkit"
fi

# Docker NVIDIA runtime (no image pull needed)
DOCKER_CMD="docker"
docker info &>/dev/null || DOCKER_CMD="sudo docker"
if $DOCKER_CMD info 2>/dev/null | grep -qi "nvidia"; then
    pass "NVIDIA runtime registered in Docker"
else
    fail "NVIDIA runtime NOT in Docker — fix: sudo nvidia-ctk runtime configure --runtime=docker && sudo systemctl restart docker"
fi

# nvidia-container-cli smoke test (catches missing ldconfig)
if nvidia-container-cli info &>/dev/null; then
    pass "nvidia-container-cli can locate GPU libraries"
else
    fail "nvidia-container-cli failed — fix: sudo ldconfig"
fi

# --- Disk Space ---
section "Disk Space"
AVAIL_GB=$(df -BG "$HOME" 2>/dev/null | awk 'NR==2{gsub(/G/,"",$4); print $4}')
if (( AVAIL_GB >= 30 )); then
    pass "Disk: ${AVAIL_GB}GB free (NGC image ~10GB, comfortable)"
elif (( AVAIL_GB >= 15 )); then
    warn "Disk: ${AVAIL_GB}GB free — tight but workable (NGC image ~10GB)"
else
    fail "Disk: ${AVAIL_GB}GB free — need at least 15GB for NGC image"
fi

# --- Port Availability ---
section "Port Availability"
for PORT in 8888 8889; do
    if ss -tlnp 2>/dev/null | grep -q ":${PORT} \|:${PORT}\t"; then
        warn "Port ${PORT} already in use — check: ss -tlnp | grep :${PORT}"
    else
        pass "Port ${PORT} available"
    fi
done

# --- Existing ML Tooling ---
section "Existing Installations"
if command -v uv &>/dev/null; then
    pass "UV installed: $(uv --version 2>/dev/null)"
else
    warn "UV not installed (run setup-uv.sh first)"
fi

if command -v nvcc &>/dev/null; then
    pass "CUDA Toolkit (nvcc): $(nvcc --version 2>/dev/null | grep -o 'release [0-9.]*')"
else
    warn "CUDA Toolkit (nvcc) not installed — not needed for Docker approach"
fi

if command -v conda &>/dev/null || command -v mamba &>/dev/null || command -v micromamba &>/dev/null; then
    warn "Conda/mamba detected — not used in this setup but won't conflict"
else
    pass "No conda/mamba (clean slate)"
fi

# --- Docker Images + Containers ---
section "Docker Images"
if command -v docker &>/dev/null && { docker info &>/dev/null || sudo docker info &>/dev/null; }; then
    NGC_IMAGES=$($DOCKER_CMD image ls nvcr.io/nvidia/pytorch --format "    {{.Tag}} ({{.Size}})" 2>/dev/null)
    if [[ -n "$NGC_IMAGES" ]]; then
        pass "NGC PyTorch image(s) already pulled:"
        echo "$NGC_IMAGES"
    else
        warn "No NGC PyTorch image found — setup-ngc.sh will pull it (~10GB)"
    fi

    JUPYTER_CONTAINER=$($DOCKER_CMD ps --filter name=jupyter-gpu --format "{{.Names}}: {{.Status}}" 2>/dev/null)
    if [[ -n "$JUPYTER_CONTAINER" ]]; then
        pass "JupyterLab container running: ${JUPYTER_CONTAINER}"
    else
        warn "No JupyterLab container running (expected before setup)"
    fi
fi

# --- Summary ---
echo ""
echo "================================"
printf "  PASS: %d  |  WARN: %d  |  FAIL: %d\n" "$PASS" "$WARN" "$FAIL"
echo "================================"

if (( FAIL == 0 )); then
    echo "  All checks passed — ready to run setup scripts"
    echo ""
    echo "  Suggested order:"
    echo "    1. bash setup-uv.sh"
    echo "    2. bash setup-ngc.sh          # pull NGC image + start JupyterLab"
    echo "    3. cloudflared tunnel --url http://localhost:8888"
else
    echo "  Fix ${FAIL} failure(s) before running setup scripts"
    exit 1
fi
