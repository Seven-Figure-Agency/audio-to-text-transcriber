#!/usr/bin/env bash
#
# audio-to-text-transcriber — one-time setup
#
# Installs everything needed to transcribe audio locally on an Apple Silicon Mac:
#   - Homebrew (checked, not auto-installed — it's a big system change)
#   - ffmpeg        (audio decoding)
#   - uv            (fast Python tool installer)
#   - parakeet-mlx  (the transcription engine — Apple Silicon only)
# Then it downloads + warms the English model so your first real run is fast.
#
# Safe to re-run: it skips anything already installed.

set -euo pipefail

BOLD=$'\033[1m'; GREEN=$'\033[0;32m'; YELLOW=$'\033[0;33m'; RED=$'\033[0;31m'; NC=$'\033[0m'
say()  { printf "%s\n" "${BOLD}$*${NC}"; }
ok()   { printf "%s\n" "${GREEN}✓ $*${NC}"; }
warn() { printf "%s\n" "${YELLOW}! $*${NC}"; }
die()  { printf "%s\n" "${RED}✗ $*${NC}" >&2; exit 1; }

MODEL="${MODEL:-mlx-community/parakeet-tdt-0.6b-v2}"

say "audio-to-text-transcriber — setup"
echo

# 1. Platform check ----------------------------------------------------------
if [[ "$(uname -s)" != "Darwin" ]]; then
  die "This tool needs macOS. Detected: $(uname -s). (The engine, parakeet-mlx, is Apple-only.)"
fi
if [[ "$(uname -m)" != "arm64" ]]; then
  die "This tool needs an Apple Silicon Mac (M1–M4). Detected an Intel Mac ($(uname -m)).
   See README.md → 'Not on Apple Silicon?' for the portable alternative."
fi
ok "Apple Silicon Mac detected ($(uname -m), macOS $(sw_vers -productVersion 2>/dev/null || echo '?'))"

# 2. Homebrew ----------------------------------------------------------------
if ! command -v brew >/dev/null 2>&1; then
  warn "Homebrew is not installed. It's the easiest way to get ffmpeg."
  echo "   Install it once with:"
  echo "     /bin/bash -c \"\$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)\""
  die "Re-run ./setup.sh after Homebrew is installed."
fi
ok "Homebrew present"

# 3. ffmpeg ------------------------------------------------------------------
if ! command -v ffmpeg >/dev/null 2>&1; then
  say "Installing ffmpeg…"
  brew install ffmpeg
fi
ok "ffmpeg present ($(ffmpeg -version | head -1 | awk '{print $3}'))"

# 4. uv ----------------------------------------------------------------------
if ! command -v uv >/dev/null 2>&1; then
  say "Installing uv (Python tool manager)…"
  curl -LsSf https://astral.sh/uv/install.sh | sh
  # uv installs to ~/.local/bin — make it visible for the rest of this script
  export PATH="$HOME/.local/bin:$PATH"
fi
command -v uv >/dev/null 2>&1 || die "uv install failed. Install manually: https://docs.astral.sh/uv/"
ok "uv present ($(uv --version | awk '{print $2}'))"

# 5. parakeet-mlx ------------------------------------------------------------
say "Installing the transcription engine (parakeet-mlx)…"
uv tool install parakeet-mlx -U
export PATH="$HOME/.local/bin:$PATH"
command -v parakeet-mlx >/dev/null 2>&1 || die "parakeet-mlx not on PATH. Add ~/.local/bin to your PATH and re-run."
ok "parakeet-mlx installed"

# 6. Pre-warm the model ------------------------------------------------------
say "Downloading + warming the English model ($MODEL)…"
echo "   (one-time ~600MB download; makes your first real transcription instant)"
WARM_DIR="$(mktemp -d)"
trap 'rm -rf "$WARM_DIR"' EXIT
ffmpeg -f lavfi -i "sine=frequency=440:duration=1" -ar 16000 "$WARM_DIR/warmup.wav" -y >/dev/null 2>&1
parakeet-mlx --model "$MODEL" --output-format txt --output-dir "$WARM_DIR" "$WARM_DIR/warmup.wav" >/dev/null 2>&1
ok "Model downloaded and warmed"

echo
say "${GREEN}Setup complete.${NC}"
echo
echo "Add uv's bin dir to your PATH if it isn't already (put this in ~/.zshrc):"
echo "    export PATH=\"\$HOME/.local/bin:\$PATH\""
echo
echo "Then transcribe any audio file with:"
echo "    ./transcribe.sh /path/to/your-audio.mp3"
