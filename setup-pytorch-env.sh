#!/usr/bin/env bash
# Create a PyTorch + CUDA 12.8 training environment using UV
# Run as: bash setup-pytorch-env.sh
# Prerequisites: UV + CUDA Toolkit 12.8 installed
set -euo pipefail

ENV_NAME="${1:-training}"
VENV_DIR="$HOME/envs/${ENV_NAME}"
PYTHON_VERSION="${PYTHON_VERSION:-3.12}"
CUDA_WHEEL="${CUDA_WHEEL:-cu128}"  # Options: cu118, cu121, cu124, cu128

echo ">>> Creating PyTorch environment: ${ENV_NAME} (Python ${PYTHON_VERSION}, ${CUDA_WHEEL})"
uv venv "$VENV_DIR" --python "${PYTHON_VERSION}"

echo ">>> Installing PyTorch (${CUDA_WHEEL})"
uv pip install --python "$VENV_DIR/bin/python" \
  torch torchvision torchaudio \
  --index-url "https://download.pytorch.org/whl/${CUDA_WHEEL}"

echo ">>> Installing ML ecosystem"
uv pip install --python "$VENV_DIR/bin/python" \
  transformers \
  accelerate \
  peft \
  bitsandbytes \
  datasets \
  tokenizers \
  sentencepiece \
  einops \
  scipy \
  numpy \
  pandas \
  matplotlib \
  wandb \
  tqdm \
  rich

echo ">>> Installing Jupyter kernel for this env"
uv pip install --python "$VENV_DIR/bin/python" ipykernel
"$VENV_DIR/bin/python" -m ipykernel install --user \
  --name "$ENV_NAME" \
  --display-name "Python ${PYTHON_VERSION} (${ENV_NAME}, ${CUDA_WHEEL})"

echo ""
echo ">>> Verifying GPU access..."
"$VENV_DIR/bin/python" -c "
import torch
print(f'PyTorch: {torch.__version__}')
print(f'CUDA available: {torch.cuda.is_available()}')
if torch.cuda.is_available():
    print(f'GPU count: {torch.cuda.device_count()}')
    for i in range(torch.cuda.device_count()):
        print(f'  GPU {i}: {torch.cuda.get_device_name(i)} ({torch.cuda.get_device_properties(i).total_memory // 1024**3}GB)')
"

echo ""
echo ">>> Environment ready: ${VENV_DIR}"
echo ">>> Activate with: source ${VENV_DIR}/bin/activate"
echo ">>> Jupyter kernel: ${ENV_NAME}"
