# ML Setup Scripts for GPU Workstations

Idempotent bash scripts to set up a deep learning workstation on Ubuntu. Designed for a clean Ubuntu 24.04 install with an NVIDIA GPU.

**Especially useful if you have a Blackwell GPU (RTX 5060 Ti / 5070 / 5080 / 5090)** — these require a Docker-first approach since PyTorch stable builds don't yet fully support sm_120.

---

## Quick Start

```bash
git clone https://github.com/zainulabidin302/ml-setup-helper-scripts-for-workstation.git
cd ml-setup-helper-scripts-for-workstation
bash setup.sh
```

`setup.sh` walks through each step interactively — skip anything you don't need.

---

## Scripts

| Script | What it does | Sudo? |
|--------|-------------|-------|
| `preflight.sh` | Read-only checks: Docker, GPU driver, disk, ports | No |
| `setup-ngc.sh` | Pull NGC PyTorch container + launch JupyterLab (**Blackwell**) | No |
| `setup-uv.sh` | Install UV (fast Python package manager) | No |
| `setup-jupyter.sh` | JupyterLab 4 as a systemd service (native) | No |
| `setup-cuda.sh` | CUDA Toolkit 12.8 (for GTX/RTX 3000/4000 series) | Yes |
| `setup-pytorch-env.sh` | PyTorch + HuggingFace stack in a UV venv (native) | No |
| `setup-mamba.sh` | Micromamba (optional conda alternative) | No |
| `setup-tunnel.sh` | Cloudflare tunnel for HTTPS access | No |

---

## Which path is right for me?

### Blackwell GPU (RTX 5060 Ti, 5070, 5080, 5090)
PyTorch stable doesn't fully support sm_120 yet. Use the NGC container:

```
preflight.sh → setup-uv.sh → setup-ngc.sh → setup-tunnel.sh
```

JupyterLab runs *inside* the container with full GPU access. No CUDA Toolkit install needed.

### Older GPU (RTX 3000 / 4000 series, A100, H100)
Native install works fine:

```
preflight.sh → setup-uv.sh → setup-cuda.sh → setup-jupyter.sh → setup-pytorch-env.sh
```

---

## Prerequisites

- Ubuntu 22.04 or 24.04
- NVIDIA driver installed (`nvidia-smi` should work)
- For NGC path: Docker + nvidia-container-toolkit installed
  ```bash
  # Install Docker
  curl -fsSL https://get.docker.com | sh
  sudo usermod -aG docker $USER

  # Install nvidia-container-toolkit
  sudo apt install nvidia-container-toolkit
  sudo nvidia-ctk runtime configure --runtime=docker
  sudo systemctl restart docker
  ```

---

## NGC Setup Details (`setup-ngc.sh`)

Pulls `nvcr.io/nvidia/pytorch:25.01-py3` (~20GB) and starts a JupyterLab container:

```bash
# Override defaults with env vars
NGC_IMAGE=nvcr.io/nvidia/pytorch:25.02-py3 \
WORKSPACE=$HOME/notebooks \
JUPYTER_PORT=8888 \
bash setup-ngc.sh
```

Container is started with `--restart unless-stopped` — survives reboots. A `docker-compose-gpu.yml` is written to your workspace for manual management.

---

## PyTorch Environment Details (`setup-pytorch-env.sh`)

```bash
# Override Python and CUDA versions
PYTHON_VERSION=3.11 CUDA_WHEEL=cu121 bash setup-pytorch-env.sh my-env

# Options for CUDA_WHEEL: cu118, cu121, cu124, cu128
```

Installs: `torch`, `transformers`, `accelerate`, `peft`, `bitsandbytes`, `datasets`, `wandb`, and more. Registers a Jupyter kernel so the env is available in JupyterLab.

---

## Troubleshooting

### `libnvidia-ml.so.1: cannot open shared object file`
```bash
sudo ldconfig
```
The NVIDIA library cache is stale. This is common on fresh driver installs.

### `Auto-detected mode as 'legacy'` + container fails
The CDI device spec is missing or references files that don't exist (e.g. `nvidia-cuda-mps-control` when CUDA Toolkit isn't installed). Use `--runtime=nvidia` explicitly instead of `--gpus all`. `setup-ngc.sh` does this automatically.

### Docker context pointing to wrong socket
```bash
docker context use default
```
Happens when Docker Desktop was previously configured on the machine.

### `systemctl --user` services die on SSH logout
```bash
loginctl enable-linger $USER
```
`setup-jupyter.sh` runs this automatically.

---

## Tested On

| Hardware | Driver | Result |
|----------|--------|--------|
| 2x RTX 5060 Ti (Blackwell, sm_120) | 580.126.09 | ✅ NGC 25.01-py3 |
| Ubuntu 24.04.3 LTS | — | ✅ |

---

## License

MIT
