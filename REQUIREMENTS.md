# Requirements & Manual Setup

`./setup.sh` does all of this automatically. This document is here for (a) understanding exactly what gets installed, and (b) installing by hand if the script fails.

---

## System requirements

| Requirement | Details |
|-------------|---------|
| **Computer** | Apple Silicon Mac — M1, M2, M3, or M4 (any variant). **Intel Macs are not supported** by the default engine. |
| **OS** | macOS 13 (Ventura) or newer. macOS 14+ recommended. |
| **Disk** | ~2 GB free (the speech model is ~600 MB; dependencies add the rest). |
| **Memory** | 8 GB RAM is enough. More is better for very long files, but the model itself is small. |
| **Internet** | Needed **once**, during setup, to download the tools and the model. After that, transcription is fully offline. |

How to confirm you're on Apple Silicon: run `uname -m`. If it prints `arm64`, you're good. If it prints `x86_64`, you're on an Intel Mac.

---

## What gets installed

| Tool | Why | Installed via |
|------|-----|---------------|
| **Homebrew** | macOS package manager (used to install ffmpeg) | You install this once — see below |
| **ffmpeg** | Decodes audio/video into something the model can read | `brew install ffmpeg` |
| **uv** | Fast, isolated Python tool installer (keeps this off your system Python) | official installer script |
| **parakeet-mlx** | The transcription engine (Parakeet model on Apple's MLX) | `uv tool install parakeet-mlx` |
| **Parakeet model** | `mlx-community/parakeet-tdt-0.6b-v2` (English), ~600 MB | auto-downloaded on first run |

---

## Manual install (if `./setup.sh` fails)

Run these one at a time.

### 1. Homebrew
If `brew --version` fails, install it:
```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
```
Follow the on-screen instructions to add `brew` to your PATH, then restart your terminal.

### 2. ffmpeg
```bash
brew install ffmpeg
```

### 3. uv
```bash
curl -LsSf https://astral.sh/uv/install.sh | sh
```
This installs `uv` into `~/.local/bin`. Add that to your PATH by putting this line in `~/.zshrc`:
```bash
export PATH="$HOME/.local/bin:$PATH"
```
Then open a new terminal (or run `source ~/.zshrc`).

### 4. The transcription engine
```bash
uv tool install parakeet-mlx -U
```
Confirm it worked:
```bash
parakeet-mlx --help
```

### 5. Download the model (optional pre-warm)
The model downloads automatically the first time you transcribe. To pre-download it now so your first real run is instant:
```bash
ffmpeg -f lavfi -i "sine=frequency=440:duration=1" -ar 16000 /tmp/warmup.wav -y
parakeet-mlx --model mlx-community/parakeet-tdt-0.6b-v2 --output-dir /tmp /tmp/warmup.wav
```

---

## Verifying the install

```bash
uname -m                 # → arm64
ffmpeg -version          # → prints a version
uv --version             # → prints a version
parakeet-mlx --help      # → prints usage
```

If all four succeed, you're ready:
```bash
./transcribe.sh /path/to/any-audio.mp3
```

---

## Troubleshooting

**`parakeet-mlx: command not found`**
`~/.local/bin` isn't on your PATH. Add `export PATH="$HOME/.local/bin:$PATH"` to `~/.zshrc`, then open a new terminal. (The scripts in this repo set this automatically, so `./transcribe.sh` will still work even if your interactive shell doesn't have it.)

**`ffmpeg: command not found`**
Run `brew install ffmpeg`. If `brew` itself is missing, install Homebrew first (step 1).

**"This tool needs an Apple Silicon Mac"**
You're on an Intel Mac. The fast engine is Apple-only. Use a portable engine such as whisper.cpp instead — open an issue and we'll add a cross-platform path.

**The first transcription is slow / seems stuck**
The first run downloads the ~600 MB model. Let it finish — subsequent runs are fast (no download). `./setup.sh` pre-downloads it so this only happens once.

**A specific file errors out**
Convert it to a plain WAV first and try again:
```bash
ffmpeg -i problem-file.m4a -ar 16000 -ac 1 fixed.wav
./transcribe.sh fixed.wav
```
