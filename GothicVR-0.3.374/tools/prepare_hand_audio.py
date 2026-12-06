"""Reproduce the three VR palm sounds from a player's Build106 FMOD bank."""
import argparse
import hashlib
import os
from pathlib import Path
import re
import subprocess
import tempfile
import wave

import numpy as np


TAKES = (
    ("PalmClose", "02", .32, 7000, .105, "496a443d83dcea7488826d42cd96d3a4224ad89b93f88c32bda244a5cc151336"),
    ("PalmFlat", "06", .18, 8300, .126, "a40c611f9a5cc863ad5dcc73ec54d4282c359072af94ca22e2c7145388d119a2"),
    ("PalmFull", "09", .45, 6100, .148, "9a6db777e966884e4cd8348ed4321fc04dfc09c4cc25153ac21633e7d3332733"),
)


def render(source, dest, gain, cutoff, tail):
    with wave.open(str(source), "rb") as src:
        rate = src.getframerate()
        if src.getnchannels() != 1 or src.getsampwidth() != 2:
            raise ValueError(f"Unexpected sample format in {source.name}")
        samples = np.frombuffer(src.readframes(src.getnframes()), dtype="<i2").astype(float) / 32768
    onset = np.flatnonzero(np.abs(samples) >= .025 * np.max(np.abs(samples)))[0]
    start = max(0, onset - int(.0015 * rate))
    samples = samples[start:start + int(rate * tail)]
    t = np.arange(samples.size) / rate
    freq = np.fft.rfftfreq(2 * samples.size, 1 / rate)
    shape = (1 + gain * np.exp(-((freq - 720) / 510) ** 2)) / (1 + (freq / cutoff) ** 4)
    samples = np.fft.irfft(np.fft.rfft(samples, n=2 * samples.size) * shape, n=2 * samples.size)[:samples.size]
    samples *= np.minimum(1, t / .0007) * np.exp(-np.maximum(0, t - .020) / .050) * np.minimum(1, (tail - t) / .009)
    samples *= 10 ** (-2 / 20) / np.max(np.abs(samples))
    with wave.open(str(dest), "wb") as out:
        out.setparams((1, 2, rate, 0, "NONE", "not compressed"))
        out.writeframes(np.rint(samples * 32767).astype("<i2").tobytes())


def prepare(game, output, gore):
    bank = Path(game) / "G1R/Content/FMOD/Desktop/SFX.bank"
    destination = Path(output) / "GothicVRHandAudio"
    destination.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=destination) as folder:
        scratch = Path(folder)
        pending = []
        for take, number, gain, cutoff, tail, expected in TAKES:
            target = destination / (take + ".wav")
            if target.is_file() and hashlib.sha256(target.read_bytes()).hexdigest() == expected:
                continue
            sample = "SFX_ACTION_Clap_Single_L1_" + number
            subprocess.run([str(gore), "audio", "extract", "--bank", str(bank), "--sample", sample,
                            "--out", str(scratch)], check=True)
            source, = [f for f in scratch.glob("*.wav") if re.fullmatch(r"(?:[0-9]+_)?" + sample, f.stem)]
            candidate = scratch / target.name
            render(source, candidate, gain, cutoff, tail)
            if hashlib.sha256(candidate.read_bytes()).hexdigest() != expected:
                raise ValueError(f"{take} differs from the verified Build106 audio.")
            pending.append((candidate, target))
        for candidate, target in pending:
            os.replace(candidate, target)
    return destination


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    for arg in ("game", "output", "gore"):
        parser.add_argument(arg, type=Path)
    args = parser.parse_args()
    print(prepare(args.game, args.output, args.gore))
