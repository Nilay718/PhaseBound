"""
Procedural Audio Synthesizer for PhaseBound.
Generates authentic 44.1kHz 16-bit WAV files for:
- BGM: Seamless 125 BPM Cyberpunk/Synthwave driving music loop
- SFX Flip: Futuristic energy whoosh / phase shift
- SFX Death: Digital collapse impact and noise shatter
- SFX Game Over: Descending terminal chime
"""

import math
import struct
import wave
import os
import random

SAMPLE_RATE = 44100


def clamp(val, min_val, max_val):
    return max(min_val, min(max_val, val))


def write_wav(filename, samples, sample_rate=SAMPLE_RATE, channels=1):
    """Writes normalized 16-bit PCM WAV."""
    max_amp = max(abs(s) for s in samples) if samples else 1.0
    if max_amp < 1e-5:
        max_amp = 1.0
    # Normalize to 0.88 peak to prevent clipping
    scale = 32767.0 * 0.88 / max_amp

    with wave.open(filename, 'w') as wf:
        wf.setnchannels(channels)
        wf.setsampwidth(2)
        wf.setframerate(sample_rate)
        raw_bytes = bytearray()
        for s in samples:
            val = int(clamp(s * scale, -32767, 32767))
            raw_bytes.extend(struct.pack('<h', val))
        wf.writeframes(raw_bytes)
    print(f"Generated {filename}: {len(samples) / sample_rate:.2f}s ({len(raw_bytes)} bytes)")


# -------------------------------------------------------------
# 1. SFX: Gravity Flip (Energy Whoosh)
# -------------------------------------------------------------
def generate_sfx_flip():
    duration = 0.22
    total_samples = int(SAMPLE_RATE * duration)
    samples = []

    phase1 = 0.0
    phase2 = 0.0

    for i in range(total_samples):
        t = i / SAMPLE_RATE
        progress = t / duration

        # Exponential pitch glide from 220Hz to 880Hz
        freq = 220.0 * math.pow(4.0, progress)
        phase1 += 2.0 * math.pi * freq / SAMPLE_RATE
        phase2 += 2.0 * math.pi * (freq * 1.5) / SAMPLE_RATE

        # Combined tone: Sine + Triangle harmonic
        tone = math.sin(phase1) * 0.7 + (2.0 * abs((phase2 / math.pi) % 2.0 - 1.0) - 1.0) * 0.3

        # White noise rush
        noise = (random.random() * 2.0 - 1.0) * math.sin(math.pi * progress) * 0.35

        # Envelope: fast attack, smooth exponential decay
        env = math.sin(math.pi * math.pow(progress, 0.4))
        amp = env * (1.0 - progress * 0.85)

        samples.append((tone + noise) * amp)

    return samples


# -------------------------------------------------------------
# 2. SFX: Player Death (Digital Collapse)
# -------------------------------------------------------------
def generate_sfx_death():
    duration = 0.45
    total_samples = int(SAMPLE_RATE * duration)
    samples = []

    phase_sub = 0.0
    phase_glitch = 0.0

    for i in range(total_samples):
        t = i / SAMPLE_RATE
        progress = t / duration

        # 1. Sub punch: 130Hz -> 30Hz exponential drop
        freq_sub = 130.0 * math.exp(-t * 9.0)
        phase_sub += 2.0 * math.pi * freq_sub / SAMPLE_RATE
        sub = math.sin(phase_sub) * math.exp(-t * 8.0) * 1.2

        # 2. Digital shatter / bitcrush distortion
        noise = (random.random() * 2.0 - 1.0) * math.exp(-t * 7.0)
        # Quantize noise for 8-bit digital artifact crunch
        noise_crushed = math.floor(noise * 6.0) / 6.0

        # 3. Glitch tone: high frequency square ring
        freq_glitch = 480.0 * math.exp(-t * 4.0)
        phase_glitch += 2.0 * math.pi * freq_glitch / SAMPLE_RATE
        glitch = (1.0 if math.sin(phase_glitch) > 0 else -1.0) * math.exp(-t * 10.0) * 0.4

        sample = sub + noise_crushed * 0.8 + glitch
        samples.append(sample * (1.0 - progress))

    return samples


# -------------------------------------------------------------
# 3. SFX: Game Over (Terminal Chime)
# -------------------------------------------------------------
def generate_sfx_game_over():
    duration = 0.40
    total_samples = int(SAMPLE_RATE * duration)
    samples = []

    phase = 0.0

    for i in range(total_samples):
        t = i / SAMPLE_RATE
        progress = t / duration

        # Two-tone descent: 520Hz for first half, 390Hz for second half
        freq = 520.0 if progress < 0.4 else 390.0
        phase += 2.0 * math.pi * freq / SAMPLE_RATE

        tone = math.sin(phase) + 0.3 * math.sin(phase * 2.0)
        env = math.exp(-t * 5.0)

        samples.append(tone * env)

    return samples


# -------------------------------------------------------------
# 4. BGM: 125 BPM Driving Cyberpunk Synthwave Loop (8 bars)
# -------------------------------------------------------------
def generate_bgm_synthwave():
    bpm = 125.0
    beat_dur = 60.0 / bpm            # 0.48s per beat
    bar_dur = beat_dur * 4.0          # 1.92s per bar
    total_bars = 8
    total_duration = bar_dur * total_bars  # 15.36s
    total_samples = int(SAMPLE_RATE * total_duration)

    samples = [0.0] * total_samples

    # Frequencies (Hz)
    D2, F2, G2, A2, Bb2, C3, D3, E3, F3, G3, A3, Bb3, C4, D4, E4, F4, A4 = (
        73.42, 87.31, 98.00, 110.00, 116.54, 130.81, 146.83, 164.81,
        174.61, 196.00, 220.00, 233.08, 261.63, 293.66, 329.63, 349.23, 440.00
    )

    # Chord roots per bar: Dm, Dm, Bb, Bb, C, C, Dm, A
    bar_roots = [
        (D2, [D3, F3, A3, D4]),      # Bar 0: Dm
        (D2, [D3, F3, A3, F4]),      # Bar 1: Dm
        (Bb2, [Bb3, D4, F4, Bb3]),   # Bar 2: Bb
        (Bb2, [Bb3, D4, F4, D4]),    # Bar 3: Bb
        (C3, [C4, E4, G3, C4]),      # Bar 4: C
        (C3, [C4, E4, G3, E4]),      # Bar 5: C
        (D2, [D3, F3, A3, D4]),      # Bar 6: Dm
        (A2, [A3, C4, E4, A3])       # Bar 7: Am
    ]

    # --- Synth Bass: 16th-note rolling octave pulse ---
    sixteenth_dur = beat_dur / 4.0
    for bar_idx, (root_freq, chord_notes) in enumerate(bar_roots):
        bar_start_sample = int(bar_idx * bar_dur * SAMPLE_RATE)
        for sixteenth in range(16):
            note_start = bar_start_sample + int(sixteenth * sixteenth_dur * SAMPLE_RATE)
            note_len = int(sixteenth_dur * 0.88 * SAMPLE_RATE)

            # Alternate root and octave root
            freq = root_freq if (sixteenth % 2 == 0) else root_freq * 2.0
            phase = 0.0

            # Sidechain ducking on the kick beats (0, 4, 8, 12)
            is_beat = (sixteenth % 4 == 0)
            sidechain = 0.55 if is_beat else 1.0

            for s in range(note_len):
                idx = note_start + s
                if idx >= total_samples:
                    break
                t_note = s / SAMPLE_RATE
                phase += 2.0 * math.pi * freq / SAMPLE_RATE

                # Rich sawtooth wave with slight filter env
                saw = 2.0 * ((phase / (2.0 * math.pi)) % 1.0) - 1.0
                env = math.exp(-t_note * 18.0) * sidechain
                samples[idx] += saw * env * 0.42

    # --- Drums: Kick, Snare, Hi-Hats ---
    for bar_idx in range(total_bars):
        bar_start_sample = int(bar_idx * bar_dur * SAMPLE_RATE)

        # 4-on-the-floor Kick (beats 0, 1, 2, 3)
        for beat in range(4):
            kick_start = bar_start_sample + int(beat * beat_dur * SAMPLE_RATE)
            kick_len = int(0.24 * SAMPLE_RATE)
            k_phase = 0.0
            for s in range(kick_len):
                idx = kick_start + s
                if idx >= total_samples:
                    break
                t_k = s / SAMPLE_RATE
                k_freq = 135.0 * math.exp(-t_k * 22.0) + 38.0
                k_phase += 2.0 * math.pi * k_freq / SAMPLE_RATE
                k_amp = math.exp(-t_k * 14.0)
                click = (1.0 if s < 80 else 0.0) * 0.3
                samples[idx] += (math.sin(k_phase) + click) * k_amp * 0.65

        # Snare on beats 1 and 3 (0-indexed beats 1 and 3)
        for beat in [1, 3]:
            snare_start = bar_start_sample + int(beat * beat_dur * SAMPLE_RATE)
            snare_len = int(0.20 * SAMPLE_RATE)
            s_phase = 0.0
            for s in range(snare_len):
                idx = snare_start + s
                if idx >= total_samples:
                    break
                t_s = s / SAMPLE_RATE
                s_phase += 2.0 * math.pi * 185.0 / SAMPLE_RATE
                body = math.sin(s_phase) * math.exp(-t_s * 25.0)
                noise = (random.random() * 2.0 - 1.0) * math.exp(-t_s * 16.0)
                samples[idx] += (body * 0.4 + noise * 0.6) * 0.50

        # Hi-Hats on 16th notes
        for sixteenth in range(16):
            hat_start = bar_start_sample + int(sixteenth * sixteenth_dur * SAMPLE_RATE)
            hat_len = int(0.045 * SAMPLE_RATE)
            is_offbeat = (sixteenth % 4 == 2)
            hat_vol = 0.28 if is_offbeat else 0.16
            for s in range(hat_len):
                idx = hat_start + s
                if idx >= total_samples:
                    break
                t_h = s / SAMPLE_RATE
                noise = (random.random() * 2.0 - 1.0) * math.exp(-t_h * 55.0)
                samples[idx] += noise * hat_vol

    # --- Cyber Arp: 16th-note energetic futuristic melody ---
    for bar_idx, (root_freq, chord_notes) in enumerate(bar_roots):
        bar_start_sample = int(bar_idx * bar_dur * SAMPLE_RATE)
        # Filter sweeps upward over the 8 bars
        filter_bright = 0.25 + 0.55 * (bar_idx / 8.0)

        for sixteenth in range(16):
            note_idx = sixteenth % len(chord_notes)
            freq = chord_notes[note_idx]
            note_start = bar_start_sample + int(sixteenth * sixteenth_dur * SAMPLE_RATE)
            note_len = int(sixteenth_dur * 0.75 * SAMPLE_RATE)
            phase = 0.0

            for s in range(note_len):
                idx = note_start + s
                if idx >= total_samples:
                    break
                t_n = s / SAMPLE_RATE
                phase += 2.0 * math.pi * freq / SAMPLE_RATE

                # Pulse + square harmonic
                square = 1.0 if math.sin(phase) > 0 else -1.0
                sine = math.sin(phase)
                tone = (sine * 0.7 + square * 0.3 * filter_bright)
                env = math.exp(-t_n * 24.0)
                samples[idx] += tone * env * 0.24

    # Ensure seamless looping by applying tiny 10ms crossfade at boundaries
    fade_len = int(0.01 * SAMPLE_RATE)
    for i in range(fade_len):
        w = i / fade_len
        # Blend the very end with the very beginning
        start_val = samples[i]
        end_val = samples[total_samples - fade_len + i]
        blended = end_val * (1.0 - w) + start_val * w
        samples[i] = blended
        samples[total_samples - fade_len + i] = blended

    return samples


# -------------------------------------------------------------
# 4B. BGM World 2: 128 BPM Industrial Techno / EBM Loop (8 bars)
# -------------------------------------------------------------
def generate_bgm_reactor_zone():
    random.seed(4202)
    bpm = 128.0
    beat_dur = 60.0 / bpm            # 0.46875s
    bar_dur = beat_dur * 4.0          # 1.875s
    total_bars = 8
    total_duration = bar_dur * total_bars  # 15.00s
    total_samples = int(SAMPLE_RATE * total_duration)

    samples = [0.0] * total_samples

    F1, C2, Db2, Eb2, F2, Ab2, Bb2, C3, Db3, Eb3, F3, C4 = (
        43.65, 65.41, 69.30, 77.78, 87.31, 103.83, 116.54, 130.81, 138.59, 155.56, 174.61, 261.63
    )

    bar_roots = [
        (F1, [F2, Ab2, C3, F3]),
        (F1, [F2, Ab2, Db3, F3]),
        (Db2, [Db3, F3, Ab2, Db3]),
        (Eb2, [Eb3, 98.0, Bb2, Eb3]),
        (F1, [F2, Ab2, C3, F3]),
        (F1, [F2, Ab2, Db3, F3]),
        (Db2, [Db3, F3, Ab2, Db3]),
        (C2, [C3, Eb3, 98.0, C4])
    ]

    sixteenth_dur = beat_dur / 4.0

    # 1. EBM Pounding 16th Bassline
    for bar_idx, (root_freq, chord_notes) in enumerate(bar_roots):
        bar_start_sample = int(bar_idx * bar_dur * SAMPLE_RATE)
        for sixteenth in range(16):
            note_start = bar_start_sample + int(sixteenth * sixteenth_dur * SAMPLE_RATE)
            note_len = int(sixteenth_dur * 0.85 * SAMPLE_RATE)

            if sixteenth % 4 == 0:
                freq = root_freq * 2.0
            elif sixteenth % 2 == 1:
                freq = root_freq * 4.0
            else:
                freq = root_freq * 3.0

            phase = 0.0
            for s in range(note_len):
                idx = note_start + s
                if idx >= total_samples:
                    break
                t_note = s / SAMPLE_RATE
                phase += 2.0 * math.pi * freq / SAMPLE_RATE
                saw = 2.0 * ((phase / (2.0 * math.pi)) % 1.0) - 1.0
                square = 1.0 if math.sin(phase) > 0.0 else -1.0
                tone = math.tanh((saw * 0.7 + square * 0.4) * 2.2)
                env = math.exp(-t_note * 20.0)
                sidechain = 0.45 if (sixteenth % 4 == 0) else 1.0
                samples[idx] += tone * env * sidechain * 0.42

    # 2. Industrial Drums
    for bar_idx in range(total_bars):
        bar_start_sample = int(bar_idx * bar_dur * SAMPLE_RATE)

        # 4-on-the-floor kick
        for beat in range(4):
            kick_start = bar_start_sample + int(beat * beat_dur * SAMPLE_RATE)
            kick_len = int(0.26 * SAMPLE_RATE)
            k_phase = 0.0
            for s in range(kick_len):
                idx = kick_start + s
                if idx >= total_samples:
                    break
                t_k = s / SAMPLE_RATE
                k_freq = 150.0 * math.exp(-t_k * 24.0) + 42.0
                k_phase += 2.0 * math.pi * k_freq / SAMPLE_RATE
                k_raw = math.sin(k_phase) * 1.5
                k_drive = math.tanh(k_raw) * math.exp(-t_k * 13.0)
                click = (1.0 if s < 60 else 0.0) * 0.35
                samples[idx] += (k_drive + click) * 0.70

        # Anvil clank on beats 1 and 3
        for beat in [1, 3]:
            snare_start = bar_start_sample + int(beat * beat_dur * SAMPLE_RATE)
            snare_len = int(0.24 * SAMPLE_RATE)
            m_phase1 = 0.0
            m_phase2 = 0.0
            for s in range(snare_len):
                idx = snare_start + s
                if idx >= total_samples:
                    break
                t_s = s / SAMPLE_RATE
                m_phase1 += 2.0 * math.pi * 320.0 / SAMPLE_RATE
                m_phase2 += 2.0 * math.pi * 840.0 / SAMPLE_RATE
                metal = (math.sin(m_phase1) * 0.5 + math.sin(m_phase2) * 0.5) * math.exp(-t_s * 18.0)
                steam_noise = (random.random() * 2.0 - 1.0) * math.exp(-t_s * 14.0)
                samples[idx] += (metal * 0.45 + steam_noise * 0.55) * 0.55

        # Hi-Hats
        for sixteenth in range(16):
            hat_start = bar_start_sample + int(sixteenth * sixteenth_dur * SAMPLE_RATE)
            hat_len = int(0.04 * SAMPLE_RATE)
            is_offbeat = (sixteenth % 4 == 2)
            hat_vol = 0.32 if is_offbeat else 0.14
            for s in range(hat_len):
                idx = hat_start + s
                if idx >= total_samples:
                    break
                t_h = s / SAMPLE_RATE
                noise = (random.random() * 2.0 - 1.0) * math.exp(-t_h * 65.0)
                samples[idx] += noise * hat_vol

    # 3. Rhythmic Pulsing Plasma Stabs
    for bar_idx, (root_freq, chord_notes) in enumerate(bar_roots):
        bar_start_sample = int(bar_idx * bar_dur * SAMPLE_RATE)
        for sixteenth in [2, 6, 8, 12, 14]:
            stab_start = bar_start_sample + int(sixteenth * sixteenth_dur * SAMPLE_RATE)
            stab_len = int(sixteenth_dur * 1.5 * SAMPLE_RATE)
            phase = 0.0
            for s in range(stab_len):
                idx = stab_start + s
                if idx >= total_samples:
                    break
                t_st = s / SAMPLE_RATE
                freq = chord_notes[sixteenth % len(chord_notes)]
                phase += 2.0 * math.pi * freq / SAMPLE_RATE
                tone = math.sin(phase) + 0.4 * math.sin(phase * 2.0)
                env = math.exp(-t_st * 16.0)
                samples[idx] += tone * env * 0.26

    # 10ms boundary crossfade
    fade_len = int(0.01 * SAMPLE_RATE)
    for i in range(fade_len):
        w = i / fade_len
        start_val = samples[i]
        end_val = samples[total_samples - fade_len + i]
        blended = end_val * (1.0 - w) + start_val * w
        samples[i] = blended
        samples[total_samples - fade_len + i] = blended

    return samples


# -------------------------------------------------------------
# 4C. BGM World 3: 120 BPM Dark Ambient Glitch Loop (8 bars)
# -------------------------------------------------------------
def generate_bgm_lost_sector():
    random.seed(3033)
    bpm = 120.0
    beat_dur = 60.0 / bpm            # 0.50s
    bar_dur = beat_dur * 4.0          # 2.00s
    total_bars = 8
    total_duration = bar_dur * total_bars  # 16.00s
    total_samples = int(SAMPLE_RATE * total_duration)

    samples = [0.0] * total_samples

    C2, Eb2, F2, G2, Ab2, Bb2, C3, Eb3, G3, C4 = (
        65.41, 77.78, 87.31, 98.00, 103.83, 116.54, 130.81, 155.56, 196.00, 261.63
    )
    bar_roots = [
        (C2, [C3, Eb3, G3]),
        (Ab2, [C3, Eb3, Ab2]),
        (Eb2, [Bb2, Eb3, G3]),
        (Bb2, [Bb2, 146.83, F2]),
        (C2, [C3, Eb3, G3]),
        (Ab2, [C3, Eb3, Ab2]),
        (F2, [C3, 174.61, Ab2]),
        (G2, [123.47, 146.83, G3])
    ]

    sixteenth_dur = beat_dur / 4.0

    # 1. Dark Sub-Bass Drone
    for bar_idx, (root_freq, chord_notes) in enumerate(bar_roots):
        bar_start_sample = int(bar_idx * bar_dur * SAMPLE_RATE)
        bar_samples = int(bar_dur * SAMPLE_RATE)
        phase = 0.0
        for s in range(bar_samples):
            idx = bar_start_sample + s
            if idx >= total_samples:
                break
            t = s / SAMPLE_RATE
            phase += 2.0 * math.pi * root_freq / SAMPLE_RATE
            sub = math.sin(phase) + 0.3 * math.sin(phase * 2.0)
            tremolo = 0.8 + 0.2 * math.sin(2.0 * math.pi * 1.5 * t)
            samples[idx] += sub * tremolo * 0.38

    # 2. Haunting Choir Pad
    for bar_idx, (root_freq, chord_notes) in enumerate(bar_roots):
        bar_start_sample = int(bar_idx * bar_dur * SAMPLE_RATE)
        bar_samples = int(bar_dur * SAMPLE_RATE)
        for note in chord_notes:
            phase = 0.0
            phase_detune = 0.0
            for s in range(bar_samples):
                idx = bar_start_sample + s
                if idx >= total_samples:
                    break
                t = s / SAMPLE_RATE
                phase += 2.0 * math.pi * note / SAMPLE_RATE
                phase_detune += 2.0 * math.pi * (note * 1.004) / SAMPLE_RATE
                pad = (math.sin(phase) + math.sin(phase_detune)) * 0.5
                env = math.sin(math.pi * clamp(s / bar_samples, 0.0, 1.0))
                samples[idx] += pad * env * 0.18

    # 3. Glitch Breakbeat
    for bar_idx in range(total_bars):
        bar_start_sample = int(bar_idx * bar_dur * SAMPLE_RATE)

        # Kicks on 16ths: 0, 6, 10
        for sixteenth in [0, 6, 10]:
            k_start = bar_start_sample + int(sixteenth * sixteenth_dur * SAMPLE_RATE)
            k_len = int(0.22 * SAMPLE_RATE)
            k_phase = 0.0
            for s in range(k_len):
                idx = k_start + s
                if idx >= total_samples:
                    break
                t_k = s / SAMPLE_RATE
                k_freq = 120.0 * math.exp(-t_k * 20.0) + 36.0
                k_phase += 2.0 * math.pi * k_freq / SAMPLE_RATE
                samples[idx] += math.sin(k_phase) * math.exp(-t_k * 12.0) * 0.62

        # Snares
        for sixteenth, vol in [(4, 0.50), (7, 0.22), (12, 0.50), (14, 0.25)]:
            sn_start = bar_start_sample + int(sixteenth * sixteenth_dur * SAMPLE_RATE)
            sn_len = int(0.18 * SAMPLE_RATE)
            sn_phase = 0.0
            for s in range(sn_len):
                idx = sn_start + s
                if idx >= total_samples:
                    break
                t_sn = s / SAMPLE_RATE
                sn_phase += 2.0 * math.pi * 210.0 / SAMPLE_RATE
                tone = math.sin(sn_phase) * math.exp(-t_sn * 28.0)
                noise = (random.random() * 2.0 - 1.0) * math.exp(-t_sn * 22.0)
                samples[idx] += (tone * 0.35 + noise * 0.65) * vol

        # Glitch clicks
        for sixteenth in [3, 9, 13]:
            g_start = bar_start_sample + int(sixteenth * sixteenth_dur * SAMPLE_RATE)
            g_len = int(0.06 * SAMPLE_RATE)
            for s in range(g_len):
                idx = g_start + s
                if idx >= total_samples:
                    break
                click = (1.0 if s % 6 < 3 else -1.0) * math.exp(-s / (0.015 * SAMPLE_RATE))
                samples[idx] += click * 0.18

    # 10ms boundary crossfade
    fade_len = int(0.01 * SAMPLE_RATE)
    for i in range(fade_len):
        w = i / fade_len
        start_val = samples[i]
        end_val = samples[total_samples - fade_len + i]
        blended = end_val * (1.0 - w) + start_val * w
        samples[i] = blended
        samples[total_samples - fade_len + i] = blended

    return samples


# -------------------------------------------------------------
# 4D. BGM World 4: 133.33 BPM Dark Minimal Psytrance Loop (8 bars)
# -------------------------------------------------------------
def generate_bgm_void_dimension():
    random.seed(4044)
    bpm = 133.33333333333334
    beat_dur = 60.0 / bpm            # 0.45s
    bar_dur = beat_dur * 4.0          # 1.80s
    total_bars = 8
    total_duration = bar_dur * total_bars  # 14.40s
    total_samples = int(SAMPLE_RATE * total_duration)

    samples = [0.0] * total_samples

    G1, D2, Eb2, F2, G2, Bb2, C3, D3, Eb3, F3, G3, D4 = (
        49.00, 73.42, 77.78, 87.31, 98.00, 116.54, 130.81, 146.83, 155.56, 174.61, 196.00, 293.66
    )
    bar_roots = [
        (G1, [G3, Bb2, D3, F3]),
        (G1, [G3, Bb2, D3, G3]),
        (Eb2, [Eb3, G3, Bb2, Eb3]),
        (F2, [F3, 110.0, C3, F3]),
        (G1, [G3, Bb2, D3, F3]),
        (G1, [G3, Bb2, D3, G3]),
        (Eb2, [Eb3, G3, Bb2, Eb3]),
        (D2, [D3, F3, 110.0, D4])
    ]

    sixteenth_dur = beat_dur / 4.0

    # 1. Psytrance Rolling Bass (K-B-B-B)
    for bar_idx, (root_freq, chord_notes) in enumerate(bar_roots):
        bar_start_sample = int(bar_idx * bar_dur * SAMPLE_RATE)
        for beat in range(4):
            beat_start = bar_start_sample + int(beat * beat_dur * SAMPLE_RATE)
            for b_idx in [1, 2, 3]:
                bass_start = beat_start + int(b_idx * sixteenth_dur * SAMPLE_RATE)
                bass_len = int(sixteenth_dur * 0.82 * SAMPLE_RATE)
                phase = 0.0
                freq = root_freq * 2.0
                for s in range(bass_len):
                    idx = bass_start + s
                    if idx >= total_samples:
                        break
                    t = s / SAMPLE_RATE
                    phase += 2.0 * math.pi * freq / SAMPLE_RATE
                    saw = 2.0 * ((phase / (2.0 * math.pi)) % 1.0) - 1.0
                    env = math.exp(-t * 22.0)
                    samples[idx] += saw * env * 0.44

    # 2. Punchy Psy Kick & Hi-Hats
    for bar_idx in range(total_bars):
        bar_start_sample = int(bar_idx * bar_dur * SAMPLE_RATE)
        for beat in range(4):
            kick_start = bar_start_sample + int(beat * beat_dur * SAMPLE_RATE)
            kick_len = int(0.22 * SAMPLE_RATE)
            k_phase = 0.0
            for s in range(kick_len):
                idx = kick_start + s
                if idx >= total_samples:
                    break
                t_k = s / SAMPLE_RATE
                k_freq = 160.0 * math.exp(-t_k * 26.0) + 48.0
                k_phase += 2.0 * math.pi * k_freq / SAMPLE_RATE
                click = (1.0 if s < 50 else 0.0) * 0.4
                samples[idx] += (math.sin(k_phase) + click) * math.exp(-t_k * 14.0) * 0.68

        # Open Hats on offbeats
        for beat in range(4):
            hat_start = bar_start_sample + int((beat * 4 + 2) * sixteenth_dur * SAMPLE_RATE)
            hat_len = int(0.09 * SAMPLE_RATE)
            for s in range(hat_len):
                idx = hat_start + s
                if idx >= total_samples:
                    break
                t_h = s / SAMPLE_RATE
                noise = (random.random() * 2.0 - 1.0) * math.exp(-t_h * 38.0)
                samples[idx] += noise * 0.28

    # 3. Cosmic Arpeggios
    for bar_idx, (root_freq, chord_notes) in enumerate(bar_roots):
        bar_start_sample = int(bar_idx * bar_dur * SAMPLE_RATE)
        for sixteenth in range(16):
            arp_start = bar_start_sample + int(sixteenth * sixteenth_dur * SAMPLE_RATE)
            arp_len = int(sixteenth_dur * 0.70 * SAMPLE_RATE)
            note = chord_notes[sixteenth % len(chord_notes)]
            phase = 0.0
            for s in range(arp_len):
                idx = arp_start + s
                if idx >= total_samples:
                    break
                t_a = s / SAMPLE_RATE
                phase += 2.0 * math.pi * note / SAMPLE_RATE
                mod = 0.3 * math.sin(phase * 3.0)
                tone = math.sin(phase + mod)
                env = math.exp(-t_a * 20.0)
                samples[idx] += tone * env * 0.22

    # 10ms boundary crossfade
    fade_len = int(0.01 * SAMPLE_RATE)
    for i in range(fade_len):
        w = i / fade_len
        start_val = samples[i]
        end_val = samples[total_samples - fade_len + i]
        blended = end_val * (1.0 - w) + start_val * w
        samples[i] = blended
        samples[total_samples - fade_len + i] = blended

    return samples


# -------------------------------------------------------------
# 4E. BGM World 5: 150 BPM High-Energy Cyber Drum & Bass (8 bars)
# -------------------------------------------------------------
def generate_bgm_core_chamber():
    random.seed(5055)
    bpm = 150.0
    beat_dur = 60.0 / bpm            # 0.40s
    bar_dur = beat_dur * 4.0          # 1.60s
    total_bars = 8
    total_duration = bar_dur * total_bars  # 12.80s
    total_samples = int(SAMPLE_RATE * total_duration)

    samples = [0.0] * total_samples

    Eb1, Gb1, Ab1, Bb1, Eb2, Gb2, Ab2, Bb2, Db3, Eb3, Gb3, Bb3 = (
        38.89, 46.25, 51.91, 58.27, 77.78, 92.50, 103.83, 116.54, 138.59, 155.56, 185.00, 233.08
    )
    bar_roots = [
        (Eb1, [Eb3, Gb3, Bb3]),
        (Eb1, [Eb3, Ab2, Db3]),
        (Gb1, [Gb3, Bb3, Db3]),
        (Ab1, [Ab2, 130.81, Eb3]),
        (Eb1, [Eb3, Gb3, Bb3]),
        (Eb1, [Eb3, Ab2, Db3]),
        (69.30, [Db3, 174.61, Ab2]),
        (Bb1, [146.83, 174.61, Bb3])
    ]

    sixteenth_dur = beat_dur / 4.0

    # 1. Modulated Reese Bass
    for bar_idx, (root_freq, chord_notes) in enumerate(bar_roots):
        bar_start_sample = int(bar_idx * bar_dur * SAMPLE_RATE)
        bar_samples = int(bar_dur * SAMPLE_RATE)
        phase1 = 0.0
        phase2 = 0.0
        freq1 = root_freq * 2.0
        freq2 = freq1 * 1.008
        for s in range(bar_samples):
            idx = bar_start_sample + s
            if idx >= total_samples:
                break
            phase1 += 2.0 * math.pi * freq1 / SAMPLE_RATE
            phase2 += 2.0 * math.pi * freq2 / SAMPLE_RATE
            saw1 = 2.0 * ((phase1 / (2.0 * math.pi)) % 1.0) - 1.0
            saw2 = 2.0 * ((phase2 / (2.0 * math.pi)) % 1.0) - 1.0
            reese = math.tanh((saw1 + saw2) * 1.6)
            samples[idx] += reese * 0.36

    # 2. Fast 2-Step DnB Breakbeat
    for bar_idx in range(total_bars):
        bar_start_sample = int(bar_idx * bar_dur * SAMPLE_RATE)

        # Kicks on 16ths: 0, 10
        for sixteenth in [0, 10]:
            k_start = bar_start_sample + int(sixteenth * sixteenth_dur * SAMPLE_RATE)
            k_len = int(0.20 * SAMPLE_RATE)
            k_phase = 0.0
            for s in range(k_len):
                idx = k_start + s
                if idx >= total_samples:
                    break
                t_k = s / SAMPLE_RATE
                k_freq = 155.0 * math.exp(-t_k * 28.0) + 46.0
                k_phase += 2.0 * math.pi * k_freq / SAMPLE_RATE
                click = (1.0 if s < 45 else 0.0) * 0.4
                samples[idx] += (math.sin(k_phase) + click) * math.exp(-t_k * 15.0) * 0.65

        # Snappy Snares on 16ths: 4 and 12
        for sixteenth in [4, 12]:
            sn_start = bar_start_sample + int(sixteenth * sixteenth_dur * SAMPLE_RATE)
            sn_len = int(0.18 * SAMPLE_RATE)
            sn_phase = 0.0
            for s in range(sn_len):
                idx = sn_start + s
                if idx >= total_samples:
                    break
                t_sn = s / SAMPLE_RATE
                sn_phase += 2.0 * math.pi * 225.0 / SAMPLE_RATE
                body = math.sin(sn_phase) * math.exp(-t_sn * 26.0)
                noise = (random.random() * 2.0 - 1.0) * math.exp(-t_sn * 20.0)
                samples[idx] += (body * 0.4 + noise * 0.6) * 0.58

        # Shuffling Hi-Hats
        for sixteenth in range(16):
            hat_start = bar_start_sample + int(sixteenth * sixteenth_dur * SAMPLE_RATE)
            hat_len = int(0.035 * SAMPLE_RATE)
            is_accent = (sixteenth in [2, 6, 8, 14])
            h_vol = 0.28 if is_accent else 0.12
            for s in range(hat_len):
                idx = hat_start + s
                if idx >= total_samples:
                    break
                t_h = s / SAMPLE_RATE
                noise = (random.random() * 2.0 - 1.0) * math.exp(-t_h * 70.0)
                samples[idx] += noise * h_vol

    # 3. Urgent Quantum Core Siren / Cascading Alarm Arpeggio
    for bar_idx, (root_freq, chord_notes) in enumerate(bar_roots):
        bar_start_sample = int(bar_idx * bar_dur * SAMPLE_RATE)
        for sixteenth in range(16):
            arp_start = bar_start_sample + int(sixteenth * sixteenth_dur * SAMPLE_RATE)
            arp_len = int(sixteenth_dur * 0.72 * SAMPLE_RATE)
            freq = chord_notes[sixteenth % len(chord_notes)]
            phase = 0.0
            for s in range(arp_len):
                idx = arp_start + s
                if idx >= total_samples:
                    break
                t_a = s / SAMPLE_RATE
                phase += 2.0 * math.pi * freq / SAMPLE_RATE
                saw = 2.0 * ((phase / (2.0 * math.pi)) % 1.0) - 1.0
                env = math.exp(-t_a * 18.0)
                samples[idx] += saw * env * 0.22

    # 10ms boundary crossfade
    fade_len = int(0.01 * SAMPLE_RATE)
    for i in range(fade_len):
        w = i / fade_len
        start_val = samples[i]
        end_val = samples[total_samples - fade_len + i]
        blended = end_val * (1.0 - w) + start_val * w
        samples[i] = blended
        samples[total_samples - fade_len + i] = blended

    return samples


# -------------------------------------------------------------
# 5. SFX: Energy Shard Collection Chime
# -------------------------------------------------------------
def generate_sfx_shard():
    duration = 0.16
    total_samples = int(SAMPLE_RATE * duration)
    samples = []
    phase1 = 0.0
    phase2 = 0.0

    for i in range(total_samples):
        t = i / SAMPLE_RATE
        # Bright crystalline dual bell (1760Hz & 3520Hz) with fast decay
        phase1 += 2.0 * math.pi * 1760.0 / SAMPLE_RATE
        phase2 += 2.0 * math.pi * 3520.0 / SAMPLE_RATE
        env = math.exp(-t * 28.0)
        sample = (math.sin(phase1) * 0.75 + math.sin(phase2) * 0.35) * env
        samples.append(sample)
    return samples


# -------------------------------------------------------------
# 6. SFX: Phase Core Harmonic Resonance Chime
# -------------------------------------------------------------
def generate_sfx_core():
    duration = 0.45
    total_samples = int(SAMPLE_RATE * duration)
    samples = [0.0] * total_samples

    # 4-note ascending harmonic chime: D5, F#5, A5, D6
    notes = [587.33, 739.99, 880.00, 1174.66]
    note_gap = 0.06

    for n_idx, freq in enumerate(notes):
        start_sample = int(n_idx * note_gap * SAMPLE_RATE)
        note_dur = duration - (n_idx * note_gap)
        note_samples = int(note_dur * SAMPLE_RATE)
        phase = 0.0
        for s in range(note_samples):
            idx = start_sample + s
            if idx >= total_samples:
                break
            t = s / SAMPLE_RATE
            phase += 2.0 * math.pi * freq / SAMPLE_RATE
            env = math.exp(-t * 9.0)
            samples[idx] += math.sin(phase) * env * 0.45
    return samples


# -------------------------------------------------------------
# 7. SFX: Shield Power-Up Activation / Pickup
# -------------------------------------------------------------
def generate_sfx_shield_pickup():
    duration = 0.35
    total_samples = int(SAMPLE_RATE * duration)
    samples = []
    phase1 = 0.0
    phase2 = 0.0

    for i in range(total_samples):
        t = i / SAMPLE_RATE
        progress = t / duration

        # Rising cyber barrier charge: 320Hz to 1280Hz
        freq = 320.0 * math.pow(4.0, progress)
        phase1 += 2.0 * math.pi * freq / SAMPLE_RATE
        phase2 += 2.0 * math.pi * (freq * 1.5) / SAMPLE_RATE

        # Harmonic energy shimmer
        tone = math.sin(phase1) * 0.7 + math.sin(phase2) * 0.35
        # Soft resonance tail
        env = math.sin(math.pi * math.pow(progress, 0.5)) * (1.0 - progress * 0.7)
        samples.append(tone * env)

    return samples


# -------------------------------------------------------------
# 8. SFX: Shield Shatter / Barrier Rupture
# -------------------------------------------------------------
def generate_sfx_shield_break():
    duration = 0.38
    total_samples = int(SAMPLE_RATE * duration)
    samples = []

    phase_trans = 0.0
    phase_glass1 = 0.0
    phase_glass2 = 0.0

    for i in range(total_samples):
        t = i / SAMPLE_RATE

        # 1. Sharp electric crack transient: 1200Hz drop
        freq_t = 1200.0 * math.exp(-t * 35.0)
        phase_trans += 2.0 * math.pi * freq_t / SAMPLE_RATE
        crack = math.sin(phase_trans) * math.exp(-t * 22.0)

        # 2. Glassy resonant shatter tones (2100Hz & 1400Hz)
        phase_glass1 += 2.0 * math.pi * 2100.0 / SAMPLE_RATE
        phase_glass2 += 2.0 * math.pi * 1400.0 / SAMPLE_RATE
        glass = (math.sin(phase_glass1) * 0.6 + math.sin(phase_glass2) * 0.4) * math.exp(-t * 14.0)

        # 3. Electric spark noise
        noise = (random.random() * 2.0 - 1.0) * math.exp(-t * 16.0) * 0.35

        samples.append(crack * 0.85 + glass * 0.7 + noise)

    return samples


# -------------------------------------------------------------
# 9. SFX: Energy Magnet Pickup (Electromagnetic Hum & Lock-on)
# -------------------------------------------------------------
def generate_sfx_magnet_pickup():
    duration = 0.35
    total_samples = int(SAMPLE_RATE * duration)
    samples = []

    phase1 = 0.0
    phase2 = 0.0

    for i in range(total_samples):
        t = i / SAMPLE_RATE
        progress = t / duration

        # Dual magnetic carrier with vibrato / lock-on FM
        fm = math.sin(2.0 * math.pi * 18.0 * t) * 45.0
        f1 = 520.0 + (progress * 260.0) + fm
        f2 = 1040.0 + (progress * 520.0)

        phase1 += 2.0 * math.pi * f1 / SAMPLE_RATE
        phase2 += 2.0 * math.pi * f2 / SAMPLE_RATE

        tone = math.sin(phase1) * 0.65 + math.sin(phase2) * 0.35
        # Soft magnetic envelope
        env = math.sin(math.pi * math.pow(progress, 0.45)) * (1.0 - progress * 0.6)
        samples.append(tone * env)

    return samples


# -------------------------------------------------------------
# 10. SFX: Chrono Slow Pickup (Temporal Distortion / Time Warp)
# -------------------------------------------------------------
def generate_sfx_chrono_pickup():
    duration = 0.45
    total_samples = int(SAMPLE_RATE * duration)
    samples = []

    phase_bass = 0.0
    phase_shimmer = 0.0

    for i in range(total_samples):
        t = i / SAMPLE_RATE
        progress = t / duration

        # Deep descending time-warp frequency: 280Hz down to 90Hz
        freq_bass = 280.0 * math.exp(-progress * 1.8)
        # Ethereal high temporal shimmer: 1320Hz to 660Hz
        freq_shimmer = 1320.0 * math.exp(-progress * 1.2)

        phase_bass += 2.0 * math.pi * freq_bass / SAMPLE_RATE
        phase_shimmer += 2.0 * math.pi * freq_shimmer / SAMPLE_RATE

        bass = math.sin(phase_bass) * 0.75
        shimmer = math.sin(phase_shimmer) * 0.35
        # Envelope with lingering sub-bass decay
        env = math.sin(math.pi * math.pow(progress, 0.3)) * (1.0 - progress * 0.75)
        samples.append((bass + shimmer) * env)

    return samples


# -------------------------------------------------------------
# 11. SFX: Score Multiplier Pickup (Golden Cyber Arpeggio & Chime)
# -------------------------------------------------------------
def generate_sfx_multiplier_pickup():
    duration = 0.40
    total_samples = int(SAMPLE_RATE * duration)
    samples = []

    # 4-note ascending major arpeggio: D5 (587Hz), F#5 (740Hz), A5 (880Hz), D6 (1174Hz)
    notes = [
        (0.00, 0.08, 587.33),
        (0.08, 0.16, 739.99),
        (0.16, 0.24, 880.00),
        (0.24, 0.40, 1174.66)
    ]

    phase = 0.0
    phase_bell = 0.0
    phase_shimmer = 0.0

    for i in range(total_samples):
        t = i / SAMPLE_RATE

        # Find current note or default to last note with ringing decay
        cur_freq = notes[-1][2]
        note_start = notes[-1][0]
        note_end = notes[-1][1]
        for start, end, freq in notes:
            if start <= t < end:
                cur_freq = freq
                note_start = start
                note_end = end
                break

        # Main tone
        phase += 2.0 * math.pi * cur_freq / SAMPLE_RATE
        # Harmonic bell overtone (3x frequency)
        phase_bell += 2.0 * math.pi * (cur_freq * 3.0) / SAMPLE_RATE
        # Shimmering high frequency (3520Hz)
        phase_shimmer += 2.0 * math.pi * 3520.0 / SAMPLE_RATE

        tone = math.sin(phase) * 0.70 + math.sin(phase_bell) * 0.25 + math.sin(phase_shimmer) * 0.15

        # Envelope: crisp attack per note, smooth ringing decay on final note
        note_t = t - note_start
        if t < 0.24:
            # Short notes
            note_dur = note_end - note_start
            env = math.sin(math.pi * clamp(note_t / note_dur, 0.0, 1.0))
        else:
            # Final high D6 with sustained exponential bell decay
            rem_dur = duration - 0.24
            rem_t = t - 0.24
            env = math.sin(math.pi * clamp(rem_t / (rem_dur * 0.25), 0.0, 1.0)) * math.exp(-rem_t * 8.0)

        samples.append(tone * env)

    return samples


if __name__ == "__main__":
    out_dir = os.path.dirname(os.path.abspath(__file__))

    write_wav(os.path.join(out_dir, "sfx_flip.wav"), generate_sfx_flip())
    write_wav(os.path.join(out_dir, "sfx_death.wav"), generate_sfx_death())
    write_wav(os.path.join(out_dir, "sfx_game_over.wav"), generate_sfx_game_over())
    write_wav(os.path.join(out_dir, "sfx_shard.wav"), generate_sfx_shard())
    write_wav(os.path.join(out_dir, "sfx_core.wav"), generate_sfx_core())
    write_wav(os.path.join(out_dir, "sfx_shield_pickup.wav"), generate_sfx_shield_pickup())
    write_wav(os.path.join(out_dir, "sfx_shield_break.wav"), generate_sfx_shield_break())
    write_wav(os.path.join(out_dir, "sfx_magnet_pickup.wav"), generate_sfx_magnet_pickup())
    write_wav(os.path.join(out_dir, "sfx_chrono_pickup.wav"), generate_sfx_chrono_pickup())
    write_wav(os.path.join(out_dir, "sfx_multiplier_pickup.wav"), generate_sfx_multiplier_pickup())
    write_wav(os.path.join(out_dir, "bgm_cyberpunk.wav"), generate_bgm_synthwave())
    write_wav(os.path.join(out_dir, "bgm_world_2_reactor_zone.wav"), generate_bgm_reactor_zone())
    write_wav(os.path.join(out_dir, "bgm_world_3_lost_sector.wav"), generate_bgm_lost_sector())
    write_wav(os.path.join(out_dir, "bgm_world_4_void_dimension.wav"), generate_bgm_void_dimension())
    write_wav(os.path.join(out_dir, "bgm_world_5_core_chamber.wav"), generate_bgm_core_chamber())
    print("All PhaseBound audio files successfully synthesized!")


