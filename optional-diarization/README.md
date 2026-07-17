# Optional: Speaker Labels (Diarization)

**You probably don't need this.** The main tool gives you a clean, complete transcript. This add-on layers **speaker labels** ("who said what") on top of it.

Use it only if speaker attribution actually matters for your task. It's heavier to set up, and it's imperfect — on crowded calls with people talking over each other, it will occasionally mislabel who's speaking. On clean 1-on-1 or small-group audio it does well.

> **Status: provided but not yet validated on our own recordings.** The script is complete and correct in structure, but treat your first run as a test — check the labels against the audio before trusting them. If diarization turns out to be genuinely useful, we'll harden this into a first-class part of the tool.

---

## What it produces

A new file next to your audio: `<name>.speakers.txt` — the same transcript, but grouped into blocks labeled `SPEAKER_00`, `SPEAKER_01`, etc. (The labels are anonymous; the model finds *distinct* speakers but doesn't know their names — you map them to real people yourself.)

---

## Setup (one time)

1. **Install the extra dependencies** (this pulls in PyTorch, so it's a few GB):
   ```bash
   cd optional-diarization
   pip install -r requirements.txt
   ```

2. **Get a free Hugging Face token:** create one at
   <https://huggingface.co/settings/tokens>, then set it in your shell:
   ```bash
   export HF_TOKEN=hf_your_token_here
   ```

3. **Accept the model terms** (one click, required by the model authors):
   visit <https://huggingface.co/pyannote/speaker-diarization-community-1> and
   accept the conditions while logged in.

---

## Use it

First transcribe as normal (this produces the `.json` the labeler needs):
```bash
./transcribe.sh ~/Downloads/recording.mp3
```

Then add speaker labels:
```bash
python optional-diarization/diarize.py ~/Downloads/recording.mp3
```

If you know exactly how many people are on the recording, tell it — the result is better:
```bash
python optional-diarization/diarize.py ~/Downloads/recording.mp3 --speakers 2
```

---

## The honest tradeoff

Local speaker labeling got much better in 2026 (this uses pyannote's `community-1`
pipeline, ~7% error on clean audio), but:

- **Clean 1-on-1 / small group:** works well.
- **Big, overlapping, multi-person calls:** expect some mislabeling.

For messy multi-speaker recordings, a reliable alternative is to skip diarization
entirely and let an AI (Claude/ChatGPT) infer who's speaking from the *content* of
the plain transcript. That's often more accurate than automated labels on hard audio.
