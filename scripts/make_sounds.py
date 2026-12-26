#!/usr/bin/env python3
"""効果音を合成して App/Resources/Sounds/ に書き出す（素材のライセンス問題をなくすため）。

標準ライブラリ（wave・math・random）だけを使う。44.1kHz・16bit・モノラル。
使い方: python3 scripts/make_sounds.py
"""
import math
import random
import struct
import wave
from pathlib import Path

RATE = 44100
OUT = Path(__file__).resolve().parent.parent / "App" / "Resources" / "Sounds"


def write(name, samples):
    OUT.mkdir(parents=True, exist_ok=True)
    with wave.open(str(OUT / name), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, s)) * 32767)) for s in samples))


def shot():
    """発射: 短い減衰ノイズ 60ms（高い音を少し丸める）。"""
    rnd = random.Random(1)
    n = int(RATE * 0.06)
    out, prev = [], 0.0
    for i in range(n):
        t = i / n
        prev = prev * 0.55 + rnd.uniform(-1, 1) * 0.45
        out.append(prev * math.exp(-t * 6) * 0.5)
    return out


def splat():
    """着弾: 低めのポン 120ms（300Hz から 110Hz へ下がる）。"""
    rnd = random.Random(2)
    n = int(RATE * 0.12)
    out, phase = [], 0.0
    for i in range(n):
        t = i / n
        freq = 300 - 190 * t
        phase += 2 * math.pi * freq / RATE
        env = math.exp(-t * 5) * min(1, i / (RATE * 0.004))
        out.append((math.sin(phase) * 0.6 + rnd.uniform(-1, 1) * 0.12 * (1 - t)) * env)
    return out


def finish():
    """終了: 上がる 3 音 600ms（ド・ミ・ソ）。"""
    out = []
    for freq in (523.25, 659.25, 783.99):
        n = int(RATE * 0.2)
        for i in range(n):
            t = i / n
            env = min(1, i / (RATE * 0.01)) * (1 - t) ** 1.5
            s = math.sin(2 * math.pi * freq * i / RATE) + 0.3 * math.sin(4 * math.pi * freq * i / RATE)
            out.append(s * env * 0.4)
    return out


if __name__ == "__main__":
    write("shot.wav", shot())
    write("splat.wav", splat())
    write("finish.wav", finish())
    print("wrote", ", ".join(sorted(p.name for p in OUT.glob("*.wav"))))
