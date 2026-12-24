"""Fabric Game için geçici sesleri sentezler (dışarıdan hiçbir dosya indirilmez).

Kullanım:  python tools/audio/generate_sounds.py
Çıktı:     assets/audio/sfx/*.wav, assets/audio/music/workshop_loop.wav

Yalnız Python standart kütüphanesi kullanılır (wave, math, random, struct). Rastgelelik sabit
tohumludur; aynı komut her seferinde aynı dosyaları üretir. Gerçek sesler görev 5.3'ün yayın
öncesi cilasında değiştirilebilir.
"""

import math
import os
import random
import struct
import wave

RATE = 22050
ROOT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "audio")
RNG = random.Random(1907)


def write(path, samples):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    peak = max(0.001, max(abs(s) for s in samples))
    scale = 0.9 / peak if peak > 0.9 else 1.0
    with wave.open(path, "wb") as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(RATE)
        frames = b"".join(
            struct.pack("<h", int(max(-1.0, min(1.0, s * scale)) * 32767)) for s in samples
        )
        out.writeframes(frames)


def seconds(duration):
    return range(int(duration * RATE))


def envelope(i, total, attack=0.005, release=0.1):
    t = i / RATE
    end = total / RATE
    a = min(1.0, t / attack) if attack > 0 else 1.0
    r = min(1.0, (end - t) / release) if release > 0 else 1.0
    return max(0.0, a * r)


def decay(i, rate):
    return math.exp(-rate * i / RATE)


def sine(freq, i):
    return math.sin(2 * math.pi * freq * i / RATE)


def saw_wave(freq, i):
    phase = (freq * i / RATE) % 1.0
    return 2.0 * phase - 1.0


class Lowpass:
    def __init__(self, alpha):
        self.alpha = alpha
        self.value = 0.0

    def __call__(self, x):
        self.value += self.alpha * (x - self.value)
        return self.value


def click():
    n = int(0.035 * RATE)
    return [sine(1100, i) * decay(i, 140) * 0.6 for i in range(n)]


def coin():
    out = []
    for note, start in ((1318.5, 0.0), (1760.0, 0.07)):
        offset = int(start * RATE)
        n = int(0.35 * RATE)
        out.extend([0.0] * max(0, offset + n - len(out)))
        for i in range(n):
            out[offset + i] += (sine(note, i) + 0.3 * sine(note * 2, i)) * decay(i, 9) * 0.5
    return out


def saw_cut():
    n = int(0.45 * RATE)
    lp = Lowpass(0.35)
    out = []
    for i in range(n):
        wobble = 1.0 + 0.04 * math.sin(2 * math.pi * 7 * i / RATE)
        tone = saw_wave(190 * wobble, i) * 0.5 + saw_wave(380 * wobble, i) * 0.2
        noise = RNG.uniform(-1, 1) * 0.35
        out.append(lp(tone + noise) * envelope(i, n, 0.02, 0.12))
    return out


def sander():
    n = int(0.5 * RATE)
    lp = Lowpass(0.12)
    return [
        lp(RNG.uniform(-1, 1)) * (0.8 + 0.2 * sine(30, i)) * envelope(i, n, 0.03, 0.15)
        for i in range(n)
    ]


def hammer():
    n = int(0.18 * RATE)
    lp = Lowpass(0.25)
    return [
        (sine(110, i) * 0.8 + lp(RNG.uniform(-1, 1)) * 0.6) * decay(i, 28) for i in range(n)
    ]


def spray():
    n = int(0.45 * RATE)
    return [
        (RNG.uniform(-1, 1) - 0.6 * RNG.uniform(-1, 1)) * 0.35 * envelope(i, n, 0.04, 0.12)
        for i in range(n)
    ]


def defect():
    n = int(0.3 * RATE)
    out = []
    for i in range(n):
        freq = 320 - 160 * (i / n)
        out.append(saw_wave(freq, i) * 0.35 * envelope(i, n, 0.005, 0.05))
    return out


def fixed():
    n = int(0.22 * RATE)
    return [
        sine(660 + 440 * (i / n), i) * 0.5 * envelope(i, n, 0.005, 0.06) for i in range(n)
    ]


def card():
    n = int(0.28 * RATE)
    out = []
    lp = Lowpass(0.05)
    for i in range(n):
        lp.alpha = 0.03 + 0.4 * (i / n)
        out.append(lp(RNG.uniform(-1, 1)) * 0.9 * envelope(i, n, 0.02, 0.1))
    return out


def place():
    n = int(0.3 * RATE)
    out = [(sine(140, i) * 0.7) * decay(i, 22) for i in range(n)]
    for i in range(int(0.15 * RATE)):
        out[i + int(0.05 * RATE)] += sine(1600, i) * 0.15 * decay(i, 18)
    return out


def bell(freq=880.0, length=1.4):
    n = int(length * RATE)
    partials = ((1.0, 1.0), (2.0, 0.5), (2.76, 0.3), (5.4, 0.12))
    return [
        sum(sine(freq * ratio, i) * amp for ratio, amp in partials) * decay(i, 3.2) * 0.35
        for i in range(n)
    ]


def melody(notes, step, length_per_note, timbre_decay=6.0):
    total = int((step * len(notes) + length_per_note) * RATE)
    out = [0.0] * total
    for index, freq in enumerate(notes):
        start = int(index * step * RATE)
        for i in range(int(length_per_note * RATE)):
            value = (sine(freq, i) + 0.35 * sine(freq * 2, i)) * decay(i, timbre_decay) * 0.4
            out[start + i] += value
    return out


def pluck(freq, length, brightness=0.5):
    """Karplus-Strong: mızrap / tel sesi."""
    period = max(2, int(RATE / freq))
    buffer = [RNG.uniform(-1, 1) for _ in range(period)]
    out = []
    for i in range(int(length * RATE)):
        index = i % period
        nxt = (index + 1) % period
        value = buffer[index]
        buffer[index] = (value * (1 - brightness * 0.5) + buffer[nxt] * brightness * 0.5) * 0.996
        out.append(value)
    return out


def music_loop():
    """Hicaz (A) üzerinde sakin bir döngü: bas, mızraplı arpej ve yumuşak dem."""
    beat = 0.5
    bars = 16
    total = int(bars * 4 * beat * RATE)
    out = [0.0] * total
    a = 220.0
    # Hicaz dizisi: A Bb C# D E F G A
    scale = [1.0, 16 / 15, 5 / 4, 4 / 3, 3 / 2, 8 / 5, 16 / 9, 2.0]
    progression = [0, 0, 3, 3, 4, 4, 1, 0, 0, 0, 3, 3, 5, 4, 1, 0]
    pattern = [0, 2, 4, 7, 4, 2, 4, 2]
    pad = Lowpass(0.02)
    for bar, degree in enumerate(progression):
        root = a * scale[degree] / 2
        bar_start = int(bar * 4 * beat * RATE)
        for i in range(int(4 * beat * RATE)):
            position = bar_start + i
            drone = pad(saw_wave(root / 2, position) * 0.5 + saw_wave(a / 2, position) * 0.3)
            out[position] += drone * 0.12 + sine(root / 2, position) * 0.08
        for step, note_index in enumerate(pattern):
            freq = a * scale[(degree + note_index) % len(scale)]
            if (degree + note_index) >= len(scale):
                freq *= 2
            start = bar_start + int(step * beat / 2 * RATE)
            note = pluck(freq, beat * 1.6, 0.55)
            gain = 0.32 if step % 4 == 0 else 0.22
            for i, value in enumerate(note):
                if start + i < total:
                    out[start + i] += value * gain
    # Döngü dikişi duyulmasın: başı ve sonu kısa bir yumuşatmayla birleştir.
    fade = int(0.05 * RATE)
    for i in range(fade):
        k = i / fade
        out[i] *= k
        out[-1 - i] *= k
    return out


def main():
    sfx = os.path.join(ROOT, "sfx")
    sounds = {
        "click": click(),
        "coin": coin(),
        "saw": saw_cut(),
        "sander": sander(),
        "hammer": hammer(),
        "spray": spray(),
        "defect": defect(),
        "fixed": fixed(),
        "card": card(),
        "place": place(),
        "day_start": bell(880.0, 1.4),
        "day_end": melody([659.3, 523.3, 440.0], 0.18, 0.8),
        "success": melody([440.0, 554.4, 659.3, 880.0, 1108.7], 0.13, 0.9),
        "fail": melody([440.0, 415.3, 349.2, 293.7], 0.22, 0.9, 4.0),
    }
    for name, samples in sounds.items():
        write(os.path.join(sfx, name + ".wav"), samples)
    write(os.path.join(ROOT, "music", "workshop_loop.wav"), music_loop())
    print("Sesler üretildi:", ", ".join(sorted(sounds)), "+ workshop_loop")


if __name__ == "__main__":
    main()
