#!/usr/bin/env python3
"""Speaks the three lines in the opening film -> voices/*.wav
The voices are made by a computer (Kokoro, Apache-2.0), so nobody real is being imitated. To use an actor instead,
drop recordings with the same names into voices/ and run soundtrack.py again: the lips follow whatever is in there.
needs: pip install kokoro-onnx soundfile, plus kokoro-v1.0.onnx and voices-v1.0.bin from
github.com/thewh1teagle/kokoro-onnx/releases/tag/model-files-v1.0 (put them in the folder named by $KOKORO)"""
import os
import numpy as np, soundfile as sf
HERE = os.path.dirname(os.path.abspath(__file__)); K = os.environ.get("KOKORO", "/root/voice")
LINES = {"stella_1": ("af_bella", 1.10, "Turbo Luke, come in! The Backfires have us surrounded!"),
         "stella_2": ("af_bella", 1.10, "You're our only hope. Break that blockade, and save the day!"),
         "luke_1": ("am_fenrir", 1.0, "Keep the line open, Stella.")}
if __name__ == "__main__":
    from kokoro_onnx import Kokoro
    find = lambda *n: next(p for p in (os.path.join(K, x) for x in n) if os.path.exists(p))
    k = Kokoro(find("kokoro-v1.0.onnx", "kokoro.onnx"), find("voices-v1.0.bin", "voices.bin")); os.makedirs(f"{HERE}/voices", exist_ok=True)
    for name, (who, pace, words) in LINES.items():
        a, sr = k.create(words, voice=who, speed=pace, lang="en-us"); a = np.asarray(a, np.float32); on = np.where(np.abs(a) > .02)[0]
        a = a[max(on[0] - 400, 0):on[-1] + 1600]; a = a / np.abs(a).max() * .9; sf.write(f"{HERE}/voices/{name}.wav", a, sr, subtype="PCM_16"); print(name, f"{len(a) / sr:.2f}s")
