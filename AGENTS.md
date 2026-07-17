# AGENTS.md — instructions for AI assistants

This file tells an AI agent (Claude Code, Claude Desktop, ChatGPT with file/terminal access, etc.) how to drive this repo to transcribe audio. Follow it literally.

## Goal

Given a path to an audio file (or a folder of them) on an **Apple Silicon Mac**, produce a clean text transcript with timestamps — entirely locally, no cloud APIs.

## Preconditions

- Platform must be an Apple Silicon Mac. Check: `uname -m` returns `arm64`. If not, stop and tell the user this engine is Apple-only (see README → "Not on Apple Silicon?").
- The tools may not be installed yet. Check: `command -v parakeet-mlx`. If missing, run setup first.

## The workflow (input → output)

### Step 1 — one-time setup (only if not already installed)
```bash
./setup.sh
```
This installs ffmpeg, uv, and parakeet-mlx, and downloads the English model. It's safe to re-run; it skips what's already present. It may prompt the user to install Homebrew manually — relay that instruction if so.

### Step 2 — transcribe
```bash
./transcribe.sh "/absolute/path/to/audio.mp3"
```
- For a folder of files: pass the folder path instead.
- To control where transcripts land: `./transcribe.sh "<file>" "<output-dir>"`.
- The script prints per-file timing and where the outputs went.

### Step 3 — read / use the result
Outputs are written next to the audio (or in the chosen output dir), named after the audio file:
- `<name>.txt`  — plain transcript. **Use this** for reading, summarizing, or feeding back to the user.
- `<name>.srt` / `<name>.vtt` — timestamped subtitles.
- `<name>.json` — word-level timestamps (only needed for diarization).

Read the `.txt` to answer questions about the recording, summarize it, extract action items, etc.

## Notes & gotchas

- **PATH:** the engine lives in `~/.local/bin`. The scripts add this automatically. If you invoke `parakeet-mlx` directly instead of via `transcribe.sh`, first run `export PATH="$HOME/.local/bin:$PATH"`.
- **Speed:** expect roughly 1 minute of processing per 80 minutes of audio on an M4-class Mac. The first run is slower (model download).
- **Language:** default model is English. For other languages set `MODEL=mlx-community/parakeet-tdt-0.6b-v3`.
- **No speaker labels by default.** The transcript is one continuous stream. If the user needs "who said what," see `optional-diarization/` — but it's optional and imperfect. If the user just needs to know who said something in a small conversation, it is often better to infer speakers from context in the transcript than to run diarization.
- **Everything is local.** Do not suggest uploading the audio to any transcription API. That's the whole point of this tool.

## Do NOT

- Do not upload the user's audio anywhere.
- Do not re-run `./setup.sh` before every transcription — it's a one-time step.
- Do not claim diarization is enabled unless the user explicitly ran the optional add-on.
