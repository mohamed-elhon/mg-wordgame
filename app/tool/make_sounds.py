#!/usr/bin/env python3
"""توليد أصوات اللعبة القصيرة (نقرة، صح، غلط، فوز، خسارة) كملفات WAV.

بيشتغل في GitHub Actions قبل flutter pub get، وتقدر تشغله محلياً:
    python3 tool/make_sounds.py
"""
from pathlib import Path
import math
import struct
import wave

SR = 11025
OUT = Path(__file__).resolve().parent.parent / "assets" / "sounds"


def write_wav(name: str, segments) -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    frames = bytearray()
    for freq, ms, vol in segments:
        n = int(SR * ms / 1000)
        for i in range(n):
            t = i / SR
            env = min(1.0, i / (SR * 0.004)) * max(0.0, 1.0 - i / n) ** 0.5
            val = math.sin(2 * math.pi * freq * t)
            frames += struct.pack("<h", int(max(-1.0, min(1.0, val * env * vol)) * 32767))
    with wave.open(str(OUT / name), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(SR)
        f.writeframes(bytes(frames))
    print("wrote", OUT / name)


def main() -> None:
    write_wav("tap.wav", [(1250, 38, 0.5)])
    write_wav("correct.wav", [(660, 90, 0.6), (880, 140, 0.6)])
    write_wav("wrong.wav", [(190, 80, 0.55), (150, 110, 0.55)])
    write_wav("win.wav", [(523, 95, 0.6), (659, 95, 0.6), (784, 95, 0.6), (1046, 200, 0.65)])
    write_wav("lose.wav", [(392, 110, 0.55), (330, 110, 0.55), (262, 190, 0.6)])


if __name__ == "__main__":
    main()
