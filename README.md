# Speaker Identification (MFCC + GMM)

MATLAB speaker identification system built for the Speech Signal Processing
course at SUSTech, supervised by Dr. Fei Chen.

Record a few seconds of speech and the system decides which enrolled speaker it
is — or decides the voice is not on the list at all.

**93.1% accuracy** over 58 test utterances, with 15 of 16 impostor samples
correctly rejected.

## Authors

Four-person team project:

| | Contribution |
|---|---|
| Liwei Jiang (姜力维) | Model training, core algorithm tuning, demo |
| Can Lei (雷灿) | Recording and preprocessing modules, GUI design, report |
| Jiaqi Sun (孙佳琦) | Overall code architecture, audio file management, demo |
| Zihan Zeng (曾紫涵) | MFCC feature extraction, feature files, report |

## Pipeline

```
audio ─→ preprocess ─→ MFCC + CMVN ─→ GMM (16 components, EM) ─→ score ─→ decide
```

**Preprocessing** (`preprocessing/`) — mono downmix, DC removal, amplitude
normalization, resample to 8 kHz, 80–3400 Hz bandpass, then endpoint detection
driven by short-time energy and zero-crossing rate.

**Features** (`features/`) — MFCCs with CMVN, which suppresses the channel
differences you get from different microphones and recording levels.

**Models** (`models/`) — one 16-component Gaussian Mixture Model per speaker,
trained with EM.

**Decision** (`recognition/`) — average log-likelihood against every enrolled
model, then two thresholds:

- a **stranger threshold**: if the top score falls below it, the answer is
  "not enrolled"
- a **score-margin threshold**: if first and second place are too close, the
  answer is "uncertain"

That second layer is the point of the project. A plain classifier hands every
stranger to whichever enrolled user they happen to resemble most, which is
exactly the wrong failure mode for anything resembling access control.

## Running it

Open the project root in MATLAB and run:

```matlab
live_voice_gui
```

The GUI records, plays back, identifies, saves training samples, rebuilds the
voiceprint database, and loads WAV files. It draws the waveform, the
spectrogram and the MFCC map for whatever it is currently looking at.

Training and recognition share one feature-extraction entry point on purpose,
so the training set, the test set and live recordings all pass through an
identical chain. A mismatch there is the most easily missed source of error in
this kind of system.

## What is not in this repository

The voice recordings and the trained `speech_database.dat` are **not**
included. They are real voiceprints of four people, and voice is biometric
data — the same kind of signal that phone banking and call-centre systems use
for identity verification.

To use this code you will need to record your own samples: put WAV files under
`data/train/<speaker>/`, edit the speaker list at the top of
`database/train_data_database.m` to match your folder names, then press
**rebuild database** in the GUI.

## Notes

`features/pitch.m` and `features/banshengsin.m` are retained from earlier
experiments with pitch-based features; see `PITCH_FEATURE_ANALYSIS.md` and
`PITCH_DEAD_CODE_ANALYSIS.md` for why they are not in the final feature vector.
