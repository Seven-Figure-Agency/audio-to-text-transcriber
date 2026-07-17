#!/usr/bin/env bash
#
# audio-to-text-transcriber — transcribe audio to text, locally.
#
# Usage:
#   ./transcribe.sh <audio-file>            # one file
#   ./transcribe.sh <folder>                # every audio file in a folder
#   ./transcribe.sh <file> <output-dir>     # choose where transcripts go
#
# Outputs (next to the audio by default): .txt  .srt  .vtt  .json
#   .txt  = plain transcript
#   .srt  = subtitles with timestamps (play alongside the audio/video)
#   .vtt  = web subtitles
#   .json = full data incl. word-level timestamps (used by optional diarization)
#
# Env overrides:
#   MODEL          transcription model (default: English parakeet-tdt-0.6b-v2)
#                  For non-English, use: MODEL=mlx-community/parakeet-tdt-0.6b-v3
#   OUTPUT_FORMAT  txt | srt | vtt | json | all   (default: all)

set -euo pipefail

BOLD=$'\033[1m'; GREEN=$'\033[0;32m'; YELLOW=$'\033[0;33m'; RED=$'\033[0;31m'; NC=$'\033[0m'
say()  { printf "%s\n" "${BOLD}$*${NC}"; }
ok()   { printf "%s\n" "${GREEN}✓ $*${NC}"; }
die()  { printf "%s\n" "${RED}✗ $*${NC}" >&2; exit 1; }

# Make the engine visible even in a fresh shell
export PATH="$HOME/.local/bin:$PATH"

MODEL="${MODEL:-mlx-community/parakeet-tdt-0.6b-v2}"
OUTPUT_FORMAT="${OUTPUT_FORMAT:-all}"

# --- args -------------------------------------------------------------------
[[ $# -ge 1 ]] || die "Usage: ./transcribe.sh <audio-file-or-folder> [output-dir]"
INPUT="$1"
[[ -e "$INPUT" ]] || die "Not found: $INPUT"

command -v parakeet-mlx >/dev/null 2>&1 || die "Engine not installed. Run ./setup.sh first."
command -v ffprobe      >/dev/null 2>&1 || die "ffmpeg not installed. Run ./setup.sh first."

# --- build the file list ----------------------------------------------------
FILES=()
if [[ -d "$INPUT" ]]; then
  # batch: every common audio/video file in the folder
  while IFS= read -r -d '' f; do FILES+=("$f"); done < <(
    find "$INPUT" -maxdepth 1 -type f \
      \( -iname '*.mp3' -o -iname '*.m4a' -o -iname '*.wav' -o -iname '*.flac' \
      -o -iname '*.aac' -o -iname '*.ogg' -o -iname '*.opus' -o -iname '*.mp4' \
      -o -iname '*.mov' -o -iname '*.m4v' -o -iname '*.webm' \) -print0 | sort -z)
  [[ ${#FILES[@]} -gt 0 ]] || die "No audio files found in folder: $INPUT"
  DEFAULT_OUTDIR="$INPUT"
else
  FILES=("$INPUT")
  DEFAULT_OUTDIR="$(cd "$(dirname "$INPUT")" && pwd)"
fi

OUTDIR="${2:-$DEFAULT_OUTDIR}"
mkdir -p "$OUTDIR"

say "audio-to-text-transcriber"
echo "  engine : $MODEL"
echo "  files  : ${#FILES[@]}"
echo "  output : $OUTDIR"
echo

# --- transcribe each file ---------------------------------------------------
i=0
for f in "${FILES[@]}"; do
  i=$((i+1))
  name="$(basename "$f")"
  dur="$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$f" 2>/dev/null || echo 0)"
  dur_h="$(awk -v d="$dur" 'BEGIN{printf "%dm%02ds", d/60, d%60}')"

  say "[$i/${#FILES[@]}] $name  (${dur_h})"
  start=$(date +%s)

  parakeet-mlx \
    --model "$MODEL" \
    --output-format "$OUTPUT_FORMAT" \
    --output-template "{filename}" \
    --output-dir "$OUTDIR" \
    "$f"

  end=$(date +%s); elapsed=$((end-start))
  speed="$(awk -v d="$dur" -v e="$elapsed" 'BEGIN{ if(e>0) printf "%.0fx realtime", d/e; else printf "instant"}')"
  ok "done in ${elapsed}s  (${speed})"
  echo
done

say "${GREEN}All done.${NC} Transcripts are in: $OUTDIR"
