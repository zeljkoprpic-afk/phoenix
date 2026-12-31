"""Generira sve zvukove igre (chiptune WAV) u assets/audio/.

Svi efekti i glazbene dionice su vlastiti, sintetizirani tonovi (bez ROM
sadrzaja). Glazba su javno-vlasnicki chiptune aranzmani: Romance de Amor
(anonimna spanjolska romanca) i Fur Elise (L. van Beethoven).

Pokretanje: python tool/generate_audio.py
"""

from __future__ import annotations

import math
import random
import struct
import wave
from pathlib import Path

RATE = 22050
OUT = Path(__file__).resolve().parent.parent / "assets" / "audio"

_NOTE_BASE = {
    "C": 0,
    "C#": 1,
    "D": 2,
    "D#": 3,
    "E": 4,
    "F": 5,
    "F#": 6,
    "G": 7,
    "G#": 8,
    "A": 9,
    "A#": 10,
    "B": 11,
}


def hz(name: str) -> float:
    """Frekvencija note (npr. 'A4', 'F#3') u Hz (A4 = 440 Hz)."""
    letter = name[0]
    rest = name[1:]
    semitone = _NOTE_BASE[letter]
    if rest.startswith("#"):
        semitone += 1
        rest = rest[1:]
    octave = int(rest)
    midi = 12 * (octave + 1) + semitone
    return 440.0 * (2.0 ** ((midi - 69) / 12.0))


def _osc(wave_name: str, phase: float, duty: float = 0.5) -> float:
    p = phase - math.floor(phase)
    if wave_name == "square":
        return 1.0 if p < 0.5 else -1.0
    if wave_name == "pulse25":
        return 1.0 if p < 0.25 else -1.0
    if wave_name == "pulse12":
        return 1.0 if p < 0.125 else -1.0
    if wave_name == "triangle":
        return 4.0 * abs(p - 0.5) - 1.0
    if wave_name == "saw":
        return 2.0 * p - 1.0
    if wave_name == "sine":
        return math.sin(2.0 * math.pi * p)
    raise ValueError(f"nepoznati valni oblik: {wave_name}")


def tone(
    freq: float,
    dur: float,
    *,
    wave_name: str = "square",
    vol: float = 0.5,
    attack: float = 0.004,
    release: float = 0.03,
    decay: float = 0.0,
    sweep_to: float | None = None,
    duty: float = 0.5,
    vibrato: float = 0.0,
    vibrato_hz: float = 5.5,
) -> list[float]:
    """Jedan ton s linearnim attack/release, eksponencijalnim decay i sweepom."""
    n = max(1, int(dur * RATE))
    out = [0.0] * n
    phase = 0.0
    ratio = (sweep_to / freq) if sweep_to else 1.0
    for i in range(n):
        t = i / RATE
        f = freq * (ratio ** (t / dur)) if sweep_to else freq
        if vibrato:
            f *= 1.0 + vibrato * math.sin(2.0 * math.pi * vibrato_hz * t)
        phase += f / RATE
        env = 1.0
        if attack > 0 and t < attack:
            env = t / attack
        if release > 0 and t > dur - release:
            env = max(0.0, (dur - t) / release)
        if decay:
            env *= math.exp(-decay * t)
        out[i] = _osc(wave_name, phase, duty) * env * vol
    return out


def noise(
    dur: float,
    *,
    vol: float = 0.5,
    decay: float = 8.0,
    attack: float = 0.002,
    smooth: float = 0.0,
    seed: int = 1,
) -> list[float]:
    """Bijeli sum s envelopom; smooth > 0 daje priguseniji (tamniji) sum."""
    rng = random.Random(seed)
    n = max(1, int(dur * RATE))
    out = [0.0] * n
    y = 0.0
    for i in range(n):
        t = i / RATE
        x = rng.uniform(-1.0, 1.0)
        if smooth > 0:
            y += smooth * (x - y)
            x = y
        env = math.exp(-decay * t)
        if attack > 0 and t < attack:
            env *= t / attack
        out[i] = x * env * vol
    return out


def layer(*parts: tuple[list[float], float, float]) -> list[float]:
    """Slaze dijelove (uzorci, kasnjenje_u_s, pojacanje) u jedan mix."""
    total = 0
    placed = []
    for samples, delay, gain in parts:
        start = int(delay * RATE)
        placed.append((samples, start, gain))
        total = max(total, start + len(samples))
    out = [0.0] * total
    for samples, start, gain in placed:
        for i, value in enumerate(samples):
            out[start + i] += value * gain
    return out


def add_into(
    buf: list[float],
    at_sec: float,
    samples: list[float],
    gain: float = 1.0,
) -> None:
    start = int(at_sec * RATE)
    need = start + len(samples)
    if len(buf) < need:
        buf.extend([0.0] * (need - len(buf)))
    for i, value in enumerate(samples):
        buf[start + i] += value * gain


def pad_song(buf: list[float], tail: float = 0.12) -> list[float]:
    extra = int(tail * RATE)
    if len(buf) < extra:
        buf = buf + [0.0] * (extra - len(buf))
    return buf[: max(0, len(buf) - int(0.02 * RATE))] + [0.0] * int(0.02 * RATE)


# ---------------------------------------------------------------------------
# Zvucni efekti
# ---------------------------------------------------------------------------


def fx_player_shot() -> list[float]:
    return layer(
        (
            tone(1560, 0.11, wave_name="pulse25", vol=0.5, sweep_to=540, decay=9),
            0.0,
            1.0,
        ),
        (
            tone(780, 0.09, wave_name="triangle", vol=0.3, sweep_to=300, decay=13),
            0.0,
            1.0,
        ),
    )


def fx_enemy_hit() -> list[float]:
    return layer(
        (
            tone(1120, 0.075, wave_name="pulse25", vol=0.45, sweep_to=680, decay=20),
            0.0,
            1.0,
        ),
        (noise(0.045, vol=0.28, decay=34, smooth=0.5, seed=21), 0.0, 1.0),
    )


def fx_explosion_small() -> list[float]:
    return layer(
        (noise(0.32, vol=0.65, decay=10.0, smooth=0.28, seed=11), 0.0, 1.0),
        (
            tone(175, 0.24, wave_name="sine", vol=0.6, sweep_to=45, decay=9.0),
            0.0,
            1.0,
        ),
        (noise(0.12, vol=0.3, decay=26.0, smooth=0.6, seed=12), 0.01, 1.0),
    )


def fx_explosion_big() -> list[float]:
    return layer(
        (noise(0.8, vol=0.7, decay=4.6, smooth=0.2, seed=31), 0.0, 1.0),
        (
            tone(130, 0.55, wave_name="sine", vol=0.75, sweep_to=32, decay=5.0),
            0.0,
            1.0,
        ),
        (noise(0.45, vol=0.55, decay=9.0, smooth=0.3, seed=32), 0.16, 1.0),
        (
            tone(95, 0.4, wave_name="sine", vol=0.5, sweep_to=28, decay=7.0),
            0.16,
            1.0,
        ),
        (noise(0.3, vol=0.38, decay=15.0, smooth=0.5, seed=33), 0.36, 1.0),
    )


def fx_player_hit() -> list[float]:
    return layer(
        (
            tone(880, 0.72, wave_name="saw", vol=0.5, sweep_to=55, decay=3.2),
            0.0,
            1.0,
        ),
        (noise(0.65, vol=0.65, decay=4.5, smooth=0.18, seed=41), 0.0, 1.0),
        (noise(0.35, vol=0.45, decay=10.0, smooth=0.4, seed=42), 0.2, 1.0),
        (
            tone(70, 0.5, wave_name="sine", vol=0.6, sweep_to=30, decay=5.0),
            0.0,
            1.0,
        ),
    )


def fx_shield_hit() -> list[float]:
    return layer(
        (tone(1760, 0.2, wave_name="sine", vol=0.42, decay=15.0), 0.0, 1.0),
        (tone(2637, 0.15, wave_name="sine", vol=0.26, decay=20.0), 0.008, 1.0),
        (
            tone(880, 0.07, wave_name="pulse25", vol=0.24, sweep_to=1320, decay=22),
            0.0,
            1.0,
        ),
    )


def fx_shield_on() -> list[float]:
    return layer(
        (
            tone(
                230,
                0.36,
                wave_name="pulse25",
                vol=0.46,
                sweep_to=940,
                decay=2.4,
                vibrato=0.012,
            ),
            0.0,
            1.0,
        ),
        (
            tone(460, 0.32, wave_name="triangle", vol=0.26, sweep_to=1880, decay=3),
            0.0,
            1.0,
        ),
        (tone(1840, 0.2, wave_name="sine", vol=0.18, decay=9.0), 0.22, 1.0),
    )


def fx_shield_end() -> list[float]:
    return layer(
        (
            tone(920, 0.34, wave_name="pulse25", vol=0.4, sweep_to=170, decay=4.0),
            0.0,
            1.0,
        ),
        (
            tone(460, 0.3, wave_name="triangle", vol=0.24, sweep_to=95, decay=4.5),
            0.0,
            1.0,
        ),
    )


def fx_wing_hit() -> list[float]:
    return layer(
        (
            tone(1340, 0.065, wave_name="pulse25", vol=0.4, sweep_to=860, decay=24),
            0.0,
            1.0,
        ),
        (noise(0.04, vol=0.24, decay=44.0, smooth=0.5, seed=51), 0.0, 1.0),
    )


def fx_egg_hatch() -> list[float]:
    return layer(
        (noise(0.055, vol=0.36, decay=42.0, smooth=0.5, seed=61), 0.0, 1.0),
        (
            tone(320, 0.3, wave_name="sine", vol=0.42, sweep_to=980, decay=5.0),
            0.05,
            1.0,
        ),
        (
            tone(640, 0.22, wave_name="triangle", vol=0.26, sweep_to=1520, decay=7),
            0.08,
            1.0,
        ),
        (noise(0.1, vol=0.2, decay=28.0, smooth=0.7, seed=62), 0.05, 1.0),
    )


def fx_mothership_hit() -> list[float]:
    return layer(
        (
            tone(310, 0.14, wave_name="square", vol=0.4, sweep_to=185, decay=12),
            0.0,
            1.0,
        ),
        (noise(0.1, vol=0.32, decay=26.0, smooth=0.72, seed=71), 0.0, 1.0),
        (
            tone(1480, 0.07, wave_name="pulse25", vol=0.2, sweep_to=1120, decay=28),
            0.0,
            1.0,
        ),
    )


def fx_mothership_explode() -> list[float]:
    rng = random.Random(1980)
    parts: list[tuple[list[float], float, float]] = []
    for k, at in enumerate([0.0, 0.17, 0.36, 0.58, 0.82, 1.08]):
        parts.append(
            (
                noise(
                    0.55 - k * 0.03,
                    vol=0.6,
                    decay=7.0 + k,
                    smooth=0.16 + rng.uniform(0, 0.14),
                    seed=80 + k,
                ),
                at,
                1.0 - k * 0.08,
            )
        )
        parts.append(
            (
                tone(
                    120 - k * 8,
                    0.45,
                    wave_name="sine",
                    vol=0.6 - k * 0.05,
                    sweep_to=30,
                    decay=6.0,
                ),
                at,
                1.0,
            )
        )
    parts.append(
        (noise(1.1, vol=0.45, decay=2.6, smooth=0.08, seed=99), 0.1, 1.0)
    )
    parts.append(
        (
            tone(1500, 0.5, wave_name="pulse25", vol=0.14, sweep_to=180, decay=5),
            0.0,
            1.0,
        )
    )
    return layer(*parts)


def _arpeggio(
    notes: list[str],
    start: float,
    spacing: float,
    dur: float,
    *,
    wave_name: str = "pulse25",
    vol: float = 0.4,
    decay: float = 2.0,
) -> list[float]:
    parts: list[tuple[list[float], float, float]] = []
    for i, name in enumerate(notes):
        parts.append(
            (
                tone(
                    hz(name),
                    dur,
                    wave_name=wave_name,
                    vol=vol,
                    decay=decay,
                    vibrato=0.004,
                ),
                start + i * spacing,
                1.0,
            )
        )
    return layer(*parts)


def fx_extra_life() -> list[float]:
    return layer(
        (
            _arpeggio(
                ["C5", "E5", "G5", "C6", "E6"],
                0.0,
                0.085,
                0.11,
                wave_name="pulse25",
                vol=0.38,
                decay=4.0,
            ),
            0.0,
            1.0,
        ),
        (
            tone(
                1046.5,
                0.34,
                wave_name="triangle",
                vol=0.3,
                attack=0.02,
                decay=6.0,
                vibrato=0.006,
            ),
            0.36,
            1.0,
        ),
        (
            tone(
                2093.0,
                0.3,
                wave_name="sine",
                vol=0.18,
                attack=0.02,
                decay=8.0,
                vibrato=0.006,
            ),
            0.36,
            1.0,
        ),
    )


def fx_game_over() -> list[float]:
    return layer(
        (
            _arpeggio(
                ["E5", "C5", "A4", "F4"],
                0.0,
                0.17,
                0.2,
                wave_name="pulse25",
                vol=0.36,
                decay=3.0,
            ),
            0.0,
            1.0,
        ),
        (
            tone(
                220.0,
                0.5,
                wave_name="triangle",
                vol=0.36,
                attack=0.02,
                decay=4.0,
                vibrato=0.012,
                vibrato_hz=4.5,
            ),
            0.68,
            1.0,
        ),
        (
            tone(
                110.0,
                0.5,
                wave_name="triangle",
                vol=0.34,
                attack=0.02,
                decay=3.5,
            ),
            0.68,
            1.0,
        ),
    )


def fx_stage_start() -> list[float]:
    return layer(
        (
            _arpeggio(
                ["C5", "E5", "G5", "C6"],
                0.0,
                0.075,
                0.1,
                wave_name="pulse25",
                vol=0.36,
                decay=3.0,
            ),
            0.0,
            1.0,
        ),
        (
            tone(
                1046.5,
                0.32,
                wave_name="pulse25",
                vol=0.32,
                attack=0.01,
                decay=4.5,
                vibrato=0.01,
            ),
            0.3,
            1.0,
        ),
        (
            tone(
                523.25,
                0.32,
                wave_name="triangle",
                vol=0.3,
                attack=0.01,
                decay=4.0,
            ),
            0.3,
            1.0,
        ),
    )


def fx_ui_click() -> list[float]:
    return layer(
        (
            tone(1320, 0.045, wave_name="pulse25", vol=0.32, decay=34.0),
            0.0,
            1.0,
        ),
        (tone(1980, 0.03, wave_name="sine", vol=0.16, decay=40.0), 0.0, 1.0),
    )


# ---------------------------------------------------------------------------
# Glazba
# ---------------------------------------------------------------------------


def _play_melody(
    buf: list[float],
    melody: list[tuple[str, int]],
    step: float,
    *,
    wave_name: str,
    vol: float,
    gate: float = 0.92,
    decay: float = 0.6,
    octave: int = 0,
    vibrato: float = 0.004,
) -> None:
    cursor = 0
    for name, steps in melody:
        f = hz(name) * (2.0 ** octave)
        dur = steps * step * gate
        add_into(
            buf,
            cursor * step,
            tone(
                f,
                dur,
                wave_name=wave_name,
                vol=vol,
                attack=0.006,
                release=min(0.05, dur * 0.4),
                decay=decay if steps > 1 else 0.0,
                vibrato=vibrato,
            ),
        )
        cursor += steps


def song_romance() -> list[float]:
    """Romance de Amor (anonimna spanjolska romanca) — chiptune aranzman."""
    step = 0.3125  # osmina u 3/4 na 96 BPM
    bars = 8
    buf = [0.0] * int((bars * 6 * step + 0.5) * RATE)

    melody = [
        ("B4", 2), ("B4", 2), ("B4", 2),
        ("B4", 3), ("A4", 1), ("G4", 2),
        ("F#4", 2), ("G4", 2), ("A4", 2),
        ("B4", 4), ("G4", 2),
        ("F#4", 2), ("E4", 2), ("F#4", 2),
        ("G4", 2), ("F#4", 2), ("E4", 2),
        ("F#4", 4), ("D#4", 2),
        ("E4", 6),
    ]  # fmt: skip
    _play_melody(
        buf,
        melody,
        step,
        wave_name="pulse25",
        vol=0.32,
        gate=0.94,
        decay=0.7,
        vibrato=0.006,
    )

    chords = [
        ["E3", "B3", "E4", "G4", "B4", "G4"],
        ["E3", "B3", "E4", "G4", "B4", "G4"],
        ["A3", "E4", "A4", "C5", "E5", "C5"],
        ["B3", "F#4", "B4", "D#5", "F#5", "D#5"],
        ["E3", "B3", "E4", "G4", "B4", "G4"],
        ["A3", "E4", "A4", "C5", "E5", "C5"],
        ["B3", "F#4", "B4", "D#5", "F#5", "D#5"],
        ["E3", "B3", "E4", "G4", "B4", "G4"],
    ]
    roots = ["E2", "E2", "A2", "B2", "E2", "A2", "B2", "E2"]
    for bar in range(bars):
        base = bar * 6 * step
        for i, name in enumerate(chords[bar]):
            add_into(
                buf,
                base + i * step,
                tone(
                    hz(name),
                    step * 0.86,
                    wave_name="triangle",
                    vol=0.17,
                    attack=0.004,
                    release=0.03,
                ),
            )
        add_into(
            buf,
            base,
            tone(
                hz(roots[bar]),
                6 * step * 0.96,
                wave_name="triangle",
                vol=0.3,
                attack=0.02,
                release=0.08,
                decay=0.35,
            ),
        )
    return pad_song(buf)


def song_fur_elise() -> list[float]:
    """Fur Elise (L. van Beethoven) — chiptune aranzman uvodnog dijela."""
    step = 0.15
    phrase = [
        ("E5", 1), ("D#5", 1), ("E5", 1), ("D#5", 1),
        ("E5", 1), ("B4", 1), ("D5", 1), ("C5", 1), ("A4", 3),
        ("C4", 1), ("E4", 1), ("A4", 1), ("B4", 3),
        ("E4", 1), ("G#4", 1), ("B4", 1), ("C5", 3),
        ("E4", 1), ("E5", 1), ("D#5", 1), ("E5", 1),
        ("D#5", 1), ("E5", 1), ("B4", 1), ("D5", 1),
        ("C5", 1), ("A4", 3),
        ("C4", 1), ("E4", 1), ("A4", 1), ("B4", 3),
        ("E4", 1), ("C5", 1), ("B4", 1), ("A4", 4),
    ]  # fmt: skip
    total = sum(steps for _, steps in phrase)
    buf = [0.0] * int((total * step + 0.6) * RATE)
    _play_melody(
        buf,
        phrase,
        step,
        wave_name="pulse25",
        vol=0.34,
        gate=0.92,
        decay=0.5,
        vibrato=0.004,
    )

    bass = [
        (8, "A2", 3),
        (11, "A2", 3),
        (14, "E2", 3),
        (17, "E2", 3),
        (20, "A2", 3),
        (23, "E2", 3),
        (32, "A2", 3),
        (35, "A2", 3),
        (38, "E2", 3),
        (41, "E2", 2),
        (44, "A2", 4),
    ]
    for start, name, steps in bass:
        add_into(
            buf,
            start * step,
            tone(
                hz(name),
                steps * step * 0.92,
                wave_name="triangle",
                vol=0.34,
                attack=0.012,
                release=0.06,
                decay=0.35,
            ),
        )
        # Blagi gornji glas (kvinta) za puniji zvuk.
        add_into(
            buf,
            start * step + 0.02,
            tone(
                hz(name) * 1.5,
                steps * step * 0.8,
                wave_name="triangle",
                vol=0.09,
                attack=0.02,
                release=0.06,
                decay=0.8,
            ),
        )
    return pad_song(buf)


# ---------------------------------------------------------------------------
# Zapis WAV
# ---------------------------------------------------------------------------


def write_wav(name: str, samples: list[float]) -> None:
    fade = max(1, int(0.004 * RATE))
    n = len(samples)
    for i in range(min(fade, n)):
        k = i / fade
        samples[i] *= k
        samples[n - 1 - i] *= k
    peak = max(1e-9, max(abs(s) for s in samples))
    scale = 0.86 / peak if peak > 0 else 0.0
    frames = bytearray()
    for value in samples:
        v = int(max(-1.0, min(1.0, value * scale)) * 32767.0)
        frames += struct.pack("<h", v)
    path = OUT / name
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(bytes(frames))
    print(f"{name:<28} {n / RATE:5.2f} s  {len(frames) // 1024:4d} KiB")


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    effects = [
        ("player_shot.wav", fx_player_shot),
        ("enemy_hit.wav", fx_enemy_hit),
        ("explosion_small.wav", fx_explosion_small),
        ("explosion_big.wav", fx_explosion_big),
        ("player_hit.wav", fx_player_hit),
        ("shield_hit.wav", fx_shield_hit),
        ("shield_on.wav", fx_shield_on),
        ("shield_end.wav", fx_shield_end),
        ("wing_hit.wav", fx_wing_hit),
        ("egg_hatch.wav", fx_egg_hatch),
        ("mothership_hit.wav", fx_mothership_hit),
        ("mothership_explode.wav", fx_mothership_explode),
        ("extra_life.wav", fx_extra_life),
        ("game_over.wav", fx_game_over),
        ("stage_start.wav", fx_stage_start),
        ("ui_click.wav", fx_ui_click),
    ]
    for name, fn in effects:
        write_wav(name, fn())
    write_wav("music_romance.wav", song_romance())
    write_wav("music_fur_elise.wav", song_fur_elise())
    print("Gotovo:", OUT)


if __name__ == "__main__":
    main()
