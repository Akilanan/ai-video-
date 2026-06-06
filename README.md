# AI Video — vertical reel + AI avatar pipeline

Tools and assets for producing vertical (1080×1920) finance/self-improvement reels,
plus an AI talking-head avatar that lip-syncs a portrait to a (cloned) voice.

## What's in this repo

- `project/avatar/` — avatar portrait images.
- `project/voicebox/` — voice-cloning scripts/config (script text, API request templates, resumable downloader).
- `project/setup/` — **reconstruction kit** for the heavy tools (see below).

## What's excluded (and how to get it back)

Large/binary tools are **not** committed (GitHub's 100 MB limit; they're separate
upstream repos): `ComfyUI/`, `project/SadTalker/`, all model weights, virtualenvs,
and media (`*.mp4`, `*.wav`, …).

➡️ **To rebuild them on another machine, follow [`project/setup/SETUP.md`](project/setup/SETUP.md).**
It covers cloning SadTalker (with the required Windows ffmpeg patch + the exact
PyTorch/cu121 + numpy versions), ComfyUI, and installing Voicebox for voice cloning.

## Pipeline summary

1. **Voice** — clone the speaker's voice in Voicebox (Chatterbox engine, GPU) from a
   clean reference clip → narration WAV.
2. **Avatar** — SadTalker lip-syncs `avatar/avatar.png` to the narration WAV
   (`--still --preprocess full --enhancer gfpgan`) → enhanced talking-head MP4.
3. **Reel** — (optional) composite into a 1080×1920 reel with captions/b-roll.
