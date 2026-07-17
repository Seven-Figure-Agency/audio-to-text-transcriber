#!/usr/bin/env python3
"""
Optional add-on: add speaker labels ("who said what") to a transcript.

This takes the audio file plus the `.json` produced by transcribe.sh, runs
speaker diarization (pyannote community-1), and writes a speaker-labeled
transcript next to the audio: `<name>.speakers.txt`.

It does NOT change transcription — it only labels who spoke each sentence.

Usage:
    python diarize.py /path/to/audio.mp3
    python diarize.py /path/to/audio.mp3 --json /path/to/audio.json --out labeled.txt
    python diarize.py /path/to/audio.mp3 --speakers 2      # hint the speaker count

Prereqs (see this folder's README.md):
    - pip install -r requirements.txt   (installs pyannote.audio + torch)
    - a free Hugging Face token in $HF_TOKEN, and you must accept the model
      terms at https://huggingface.co/pyannote/speaker-diarization-community-1

Caveat: diarization is imperfect, especially on crowded calls with overlapping
speech. Treat the labels as a helpful draft, not ground truth.
"""

import argparse
import json
import os
import sys
from pathlib import Path


def load_sentences(json_path: Path):
    data = json.loads(json_path.read_text())
    sents = data.get("sentences")
    if not sents:
        sys.exit(f"No 'sentences' in {json_path}. Re-run transcribe.sh so it emits JSON.")
    return sents


def diarize(audio_path: Path, num_speakers: int | None):
    try:
        from pyannote.audio import Pipeline
    except ImportError:
        sys.exit("pyannote.audio not installed. Run: pip install -r requirements.txt")

    token = os.environ.get("HF_TOKEN") or os.environ.get("HUGGINGFACE_TOKEN")
    if not token:
        sys.exit(
            "Set a Hugging Face token first:  export HF_TOKEN=hf_xxx\n"
            "Get one free at https://huggingface.co/settings/tokens and accept the model\n"
            "terms at https://huggingface.co/pyannote/speaker-diarization-community-1"
        )

    print("Loading diarization model (first run downloads it)…", file=sys.stderr)
    pipeline = Pipeline.from_pretrained(
        "pyannote/speaker-diarization-community-1", use_auth_token=token
    )

    # Use Apple GPU (MPS) if available, else CPU.
    try:
        import torch
        if torch.backends.mps.is_available():
            pipeline.to(torch.device("mps"))
    except Exception:
        pass

    print("Diarizing…", file=sys.stderr)
    kwargs = {"num_speakers": num_speakers} if num_speakers else {}
    annotation = pipeline(str(audio_path), **kwargs)

    # Flatten to a list of (start, end, speaker) turns.
    turns = [(seg.start, seg.end, spk)
             for seg, _, spk in annotation.itertracks(yield_label=True)]
    turns.sort()
    return turns


def speaker_for(start: float, end: float, turns):
    """Assign the sentence to the speaker whose turn overlaps it most."""
    best, best_overlap = None, 0.0
    for t_start, t_end, spk in turns:
        overlap = max(0.0, min(end, t_end) - max(start, t_start))
        if overlap > best_overlap:
            best, best_overlap = spk, overlap
    return best or "SPEAKER_?"


def main():
    ap = argparse.ArgumentParser(description="Add speaker labels to a transcript.")
    ap.add_argument("audio", type=Path, help="the audio file you transcribed")
    ap.add_argument("--json", type=Path, help="the .json from transcribe.sh (default: alongside audio)")
    ap.add_argument("--out", type=Path, help="output path (default: <name>.speakers.txt)")
    ap.add_argument("--speakers", type=int, default=None, help="exact number of speakers, if known")
    args = ap.parse_args()

    if not args.audio.exists():
        sys.exit(f"Not found: {args.audio}")

    json_path = args.json or args.audio.with_suffix(".json")
    if not json_path.exists():
        sys.exit(f"Transcript JSON not found: {json_path}\n"
                 f"Run:  ./transcribe.sh \"{args.audio}\"   first.")

    out_path = args.out or args.audio.with_suffix("").with_name(args.audio.stem + ".speakers.txt")

    sentences = load_sentences(json_path)
    turns = diarize(args.audio, args.speakers)
    if not turns:
        sys.exit("Diarization returned no speaker turns.")

    n_speakers = len({spk for _, _, spk in turns})
    print(f"Found {n_speakers} speaker(s). Writing {out_path} …", file=sys.stderr)

    # Group consecutive sentences by the same speaker into readable blocks.
    lines, cur_spk, buf = [], None, []
    for s in sentences:
        spk = speaker_for(s["start"], s["end"], turns)
        if spk != cur_spk:
            if buf:
                lines.append(f"{cur_spk}: " + " ".join(buf).strip())
            cur_spk, buf = spk, []
        buf.append(s["text"].strip())
    if buf:
        lines.append(f"{cur_spk}: " + " ".join(buf).strip())

    out_path.write_text("\n\n".join(lines) + "\n")
    print(f"Done: {out_path}", file=sys.stderr)


if __name__ == "__main__":
    main()
