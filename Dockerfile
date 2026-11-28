FROM runpod/worker-comfyui:5.10.0-base

# 0. Triton 런타임 컴파일용 C 컴파일러(gcc) 설치
RUN apt-get update && \
    apt-get install -y --no-install-recommends build-essential python3-dev && \
    rm -rf /var/lib/apt/lists/*

# 1. ComfyUI v0.46.2 고정 및 의존성 사전 설치
RUN cd /comfyui && \
    git fetch --tags && \
    (git reset --hard v0.46.2 || git reset --hard origin/master) && \
    (/opt/venv/bin/python -m pip install --no-cache-dir -r requirements.txt || true) && \
    (/comfyui/.venv/bin/python -m pip install --no-cache-dir -r requirements.txt || true)

# 2. PyTorch cu130 업그레이드 (comfy_kitchen CUDA 가속 활성화)
RUN (/opt/venv/bin/python -m pip install --no-cache-dir --upgrade torch torchvision torchaudio --index-url https://download.pytorch.org/whl/cu130 || true) && \
    (/comfyui/.venv/bin/python -m pip install --no-cache-dir --upgrade torch torchvision torchaudio --index-url https://download.pytorch.org/whl/cu130 || true)

# 3. 부팅 시 글로벌 볼륨 모델 자동 링크
RUN printf '#!/bin/bash\n\
mkdir -p /comfyui/models/diffusion_models /comfyui/models/text_encoders /comfyui/models/vae /comfyui/models/loras\n\
find -L /runpod-volume -name "*.safetensors" -print0 2>/dev/null | while IFS= read -r -d "" f; do\n\
  ln -sf "$f" /comfyui/models/diffusion_models/\n\
  ln -sf "$f" /comfyui/models/text_encoders/\n\
  ln -sf "$f" /comfyui/models/vae/\n\
  ln -sf "$f" /comfyui/models/loras/\n\
done || true\n\
exec /start.sh\n' > /start_custom.sh && chmod +x /start_custom.sh

CMD ["/start_custom.sh"]
