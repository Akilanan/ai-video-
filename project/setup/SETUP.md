# Reconstruction guide — ComfyUI & SadTalker (and Voicebox)

`ComfyUI/` and `project/SadTalker/` are **excluded from this repo** (they are separate
upstream git repos and carry multi‑GB binaries — model weights, PyTorch CUDA DLLs —
that exceed GitHub's 100 MB file limit). This folder holds everything needed to
rebuild them on another machine.

Tested on Windows 11 + NVIDIA RTX 4050 (laptop). Commands are PowerShell-flavoured;
the `dl_*.sh` helpers run under Git Bash.

> Network note: on an SSL‑inspecting network (e.g. FortiGate), large `pip` downloads
> can silently stall. The included `dl_wheels.sh` downloads the big torch wheels with
> `curl -C - --http1.1` (resumable) which works where `pip` hangs.

---

## 1. SadTalker (avatar lip-sync) — the one with custom changes

Upstream: <https://github.com/OpenTalker/SadTalker> (built against commit `cd4c046`).

```powershell
cd project
git clone https://github.com/OpenTalker/SadTalker.git
cd SadTalker

# Python 3.10 venv (SadTalker needs the old pinned stack — do NOT use 3.12/3.13)
py -3.10 -m venv venv310

# --- Apply the custom ffmpeg fix (REQUIRED on Windows) ---
# Stock SadTalker calls bare `ffmpeg` via os.system, which fails here (ffmpeg not on
# PATH, cwd-search disabled, and cmd.exe mangles space-containing paths). The patch
# rewrites it to call the imageio_ffmpeg binary via subprocess with an arg list.
git apply ..\setup\sadtalker\videoio.py.patch

# --- Install PyTorch cu121 (resumable, avoids the pip stall) ---
copy ..\setup\sadtalker\dl_wheels.sh .
copy ..\setup\sadtalker\req_cli.txt .
bash dl_wheels.sh                                   # downloads ./wheels/*.whl (~2.5 GB)
venv310\Scripts\python -m pip install --no-cache-dir wheels\torch-2.1.2+cu121-cp310-cp310-win_amd64.whl wheels\torchvision-0.16.2+cu121-cp310-cp310-win_amd64.whl wheels\torchaudio-2.1.2+cu121-cp310-cp310-win_amd64.whl

# --- Install the rest of the deps ---
venv310\Scripts\python -m pip install -r req_cli.txt
# CRITICAL ABI fix: pinned numpy 1.21.6 crashes scipy.special ("ndarray size changed").
venv310\Scripts\python -m pip install numpy==1.23.5 numba==0.56.4 llvmlite==0.39.1

# --- Download model checkpoints ---
# Upstream helper (run under Git Bash): bash scripts/download_models.sh
# Required afterwards:
#   checkpoints/SadTalker_V0.0.2_256.safetensors
#   checkpoints/mapping_00109-model.pth.tar
#   checkpoints/mapping_00229-model.pth.tar
#   gfpgan/weights/GFPGANv1.4.pth
#   gfpgan/weights/alignment_WFLW_4HG.pth
#   gfpgan/weights/detection_Resnet50_Final.pth
#   gfpgan/weights/parsing_parsenet.pth
```

**Run it** (from the `SadTalker` dir so `checkpoints/`, `gfpgan/weights/`, `src/config/` resolve):

```powershell
venv310\Scripts\python inference.py `
  --source_image ..\avatar\avatar.png `
  --driven_audio <your_voice.wav> `
  --result_dir ..\output\avatar `
  --still --preprocess full --enhancer gfpgan
# Output: ..\output\avatar\<timestamp>.mp4  (1080x1160 portrait -> 2160x2320 enhanced, audio muxed)
```

---

## 2. ComfyUI (installed but not used in the final pipeline)

Upstream: <https://github.com/Comfy-Org/ComfyUI> (commit `ea36cb1`). The reels were made
with free stock b‑roll, not local AI generation, so ComfyUI is optional.

```powershell
git clone https://github.com/Comfy-Org/ComfyUI.git
cd ComfyUI
py -3.12 -m venv venv
venv\Scripts\python -m pip install torch torchvision torchaudio --index-url https://download.pytorch.org/whl/cu126
venv\Scripts\python -m pip install -r requirements.txt
# Place any models under ComfyUI\models\... then: venv\Scripts\python main.py
```

---

## 3. Voicebox (voice cloning) — separate desktop app

Upstream: <https://github.com/jamiepine/voicebox>. Use the **prebuilt installer**
(no Rust/Bun/Tauri build needed):

1. Download `Voicebox_0.5.0_x64-setup.exe` from the releases page (resumable: `bash project/voicebox/dl.sh <url> out.exe`).
2. Install (per-user, no admin). Launch **Voicebox** from the Start menu; it downloads
   its models on first run. Enable the GPU backend in its settings for CUDA.
3. Headless / API use: run the bundled server for a REST API on **port 8000**
   (`...\AppData\Local\Voicebox\data\backends\cuda\voicebox-server-cuda.exe --data-dir "...\AppData\Local\Voicebox\data"`).
   Clone flow: `POST /profiles` (voice_type=cloned) -> `POST /profiles/{id}/samples`
   (audio + its transcript) -> `POST /models/download` -> `POST /generate`
   (engine `chatterbox` gave the best clone) -> `GET /audio/{id}`.
   The voice reference was extracted from the original recording (`PERSONAL REEL 1.mp4`);
   the narration script is `project/voicebox/full_script.txt`.
