# PhaseBound

<p align="center">
  <img src="assets/branding/phasebound_master.png" alt="PhaseBound Header" width="720"/>
</p>

<p align="center">
  <strong>Run Between Realities</strong><br/>
  A high-speed, precision 2D cyberpunk gravity-runner built with Godot Engine 4.7.2.
</p>

<p align="center">
  <a href="https://github.com/Nilay718/PhaseBound/releases/tag/v1.0.0"><img src="https://img.shields.io/badge/Release-v1.0.0-00d4ff?style=for-the-badge&logo=github&logoColor=white" alt="Release v1.0.0"/></a>
  <img src="https://img.shields.io/badge/Engine-Godot%204.7.2-478CBF?style=for-the-badge&logo=godotengine&logoColor=white" alt="Godot 4.7.2"/>
  <img src="https://img.shields.io/badge/Platform-Android%20%7C%20Windows-green?style=for-the-badge" alt="Platform"/>
  <img src="https://img.shields.io/badge/Architecture-ARM64--v8a-blue?style=for-the-badge" alt="Architecture"/>
</p>

---

## 🚀 Quick Download

| Asset | Version | Platform | Architecture | Size |
| :--- | :---: | :---: | :---: | :---: |
| [**⬇️ Download PhaseBound v1.0.0 Release APK**](https://github.com/Nilay718/PhaseBound/releases/download/v1.0.0/PhaseBound_release.apk) | `1.0.0` | Android 7.0+ (API 24–36) | `arm64-v8a` | **34.27 MB** |

> **SHA-256 Checksum:**  
> `73fa45fd3b139191ed4b741b98553935ced3eb662019a5c04da03e9ba23ae0cc`

---

## 🎮 Overview

**PhaseBound** is a high-octane 2D cyberpunk runner set across a neon-drenched metropolis fractured between twin quantum dimensions: **Blue Reality** and **Magenta Reality**. Players pilot an agile cyber-runner navigating floor and ceiling beams, shifting reality polarity in rhythm to pass through ghost barriers while dodging lethal energy hazards.

<p align="center">
  <img src="assets/sprites/player/runner_run_cycle.gif" alt="Runner Run Cycle" width="128"/>
</p>

### Key Highlights
- **Dual-Phase Gravity Mechanics**: Atomic polarity reversal bound to vertical gravity flips.
- **Full 30-Level Campaign**: 5 distinct worlds with escalating cyber hazards and tactical 3-star directives.
- **Endless Singularity Mode**: Procedurally sequenced runner with dynamic speed acceleration and milestone cycles.
- **Personal Best Celebration System**: Immediate arcade telemetry and animated celebration banners celebrating new high scores and distance records.
- **Built for Modern Android**: Full native 144Hz high-refresh rate support, sensor landscape lock, adaptive icons, and zero-splash startup branding.

---

## ⚡ Gameplay Mechanics

<p align="center">
  <img src="assets/sprites/player/test_phase_comparison.png" alt="Phase Polarity Comparison" width="600"/>
</p>

### 1. Grounded-Only Gravity Flipping
- Gravity flips reverse the player between the floor beam ($Y=680$) and ceiling beam ($Y=40$).
- Traversal across the $592\text{ px}$ vertical corridor takes exactly $0.5833\text{ s}$ ($35\text{ ticks @ 60Hz}$).
- **Airborne Rejection**: Mid-air double-flips are strictly rejected to ensure deliberate rhythmic commitment.
- **Landing Buffer**: 100ms input buffering ensures responsive inputs when landing at high speeds.

### 2. The Universal Phase Rule
PhaseBound follows an uncompromising collision rule:
- **MATCHING PHASE = SOLID & LETHAL**: Obstacles attuned to your runner's current phase color are solid energy constructs and cause instant phase collapse upon impact.
- **OPPOSITE PHASE = TRANSLUCENT & PASS-THROUGH**: Hazards attuned to the opposite phase appear as translucent ghost echoes and pass harmlessly through your character.

### 3. Tactical Utilities & Power-Ups
All 4 in-run tactical power-ups feature dedicated audio stings, duration timers, and visual HUD badges:
- 🛡 **Phase Shield**: Deploys an electromagnetic barrier that absorbs 1 fatal collision and grants $0.8\text{ s}$ post-hit invulnerability.
- 🧲 **Energy Magnet**: Magnetizes all eligible phase-attuned Energy Shards within a $600\text{ px}$ radius for $12\text{ s}$.
- ⏱ **Chrono Slow**: Dilates temporal flow, reducing obstacle scrolling and hazard movement speed by $40\%$ for $6\text{ s}$.
- ⚡ **Score Multiplier**: Temporarily doubles score accumulation and shard values ($2\times$, stacking exponentially up to $2^N$ for multiple pickups) for $8\text{ s}$.

### 4. Collectibles
- **Energy Shards**: Attuned crystals scattered along flight paths that award points and fund cosmetic unlocks. Must match current phase to be collected.
- **Phase Cores**: Rare transcendent artifacts harbored in high-risk mid-air pockets. Collectible in both dimensions and immune to magnetic pull.

---

## 🕹 Controls

| Action | Desktop (Windows) | Mobile (Android) |
| :--- | :--- | :--- |
| **Phase Flip (Gravity)** | `Spacebar`, `Up Arrow`, or `Left Mouse Click` | **Tap Anywhere** on screen |
| **Pause Game** | `Escape`, `P`, or Pause Button | **Pause Button (❚❚)** in top-right corner |
| **Back / Dismiss** | `Escape` or Android Back gesture | Android System **Back Button / Gesture** |
| **Quick Restart** | `Spacebar` / `Left Click` on Game Over | **Tap screen** on Game Over |

---

## 🌆 Campaign Worlds & Gauntlets

The campaign features **30 authored, deterministic levels** divided across five themed sectors:

| World | Sector Name | Levels | Unique Hazard Mechanics |
| :---: | :--- | :---: | :--- |
| **W1** | **Neon City** | 1–6 | Foundational rhythms, static pylons, and introductory phase corridors. |
| **W2** | **Reactor Zone** | 7–12 | Dynamic pulsing reactor gates oscillating phase polarity on timed cycles. |
| **W3** | **The Lost Sector** | 13–18 | Cloaked relic hazards that remain neutral until runner proximity triggers phase identity. |
| **W4** | **Void Dimension** | 19–24 | Spatial instability, staccato slalom gauntlets, and void shifting anomalies. |
| **W5** | **Core Chamber** | 25–30 | The master gauntlet combining pulsing gates, cloaked traps, and rapid phase switches. |

### 3-Star Mission Objectives
Each campaign level evaluates tactical performance across 3 distinct directives:
1. **Extraction Star (★1)**: Reach the extraction gate at the end of the run.
2. **Efficiency Star (★2)**: Complete the level without exceeding the strict level Flip Budget.
3. **Collector Star (★3)**: Collect the targeted number of phase-attuned Energy Shards.

---

## ♾ Endless Mode & Personal Best Celebrations

For high-speed score chasers, **Endless Mode** offers non-stop survival:
- **Procedural Generation**: Curated pattern chunks sequenced dynamically with speed scaling from $340\text{ px/s}$ upward.
- **Quantum Singularity Cycles**: Timed milestone transitions that clear hazards and advance runner cycles (`CYCLE 01` through `CYCLE 05+`).
- **Telemetry Pause Console**: Dedicated pause menu displaying live run statistics alongside all-time personal bests.
- **Personal Best Celebration**: When a run surpasses the player's previous record, the game over screen highlights:
  - `★ NEW HIGH SCORE! ★` banner with `[Previous Best → New Best]`.
  - `★ NEW BEST DISTANCE! ★` banner with `[Previous Best → New Best]`.
  - Independent celebration evaluation, victory audio chime, and lightweight pulse animations.

---

## 🛠 Technology Stack & Architecture

- **Engine**: [Godot Engine 4.7.2 stable](https://godotengine.org/) (official build).
- **Renderer**: `GL Compatibility` (OpenGL ES 3.0 / WebGL 2.0 backend) for rock-solid performance on mobile chips.
- **Architecture**: `arm64-v8a` (64-bit Android) and `x86_64` (Windows).
- **Shaders**: Custom GLSL canvas item shaders (`cyberpunk_runner.gdshader`) for real-time phase recoloring, speed lines, and chromatic hit-effects.
- **Save Persistence**: Atomic schema-versioned file system (`user://phasebound_save.cfg`) featuring generation tracking, backup rotation, and automatic quarantine protection against save corruption.
- **Android Target**: Compiled against Android SDK 36 (target SDK 36, min SDK 24).

---

## 📱 Android Installation Guide

Follow these steps to install PhaseBound on your Android phone or tablet:

1. **Download APK**: Download [`PhaseBound_release.apk`](https://github.com/Nilay718/PhaseBound/releases/download/v1.0.0/PhaseBound_release.apk) from the [v1.0.0 Release page](https://github.com/Nilay718/PhaseBound/releases/tag/v1.0.0).
2. **Allow Installation**:
   - If downloading via Chrome or another browser, tap the downloaded APK.
   - When prompted with *"For your security, your phone is not allowed to install unknown apps from this source"*, tap **Settings** and enable **Allow from this source**.
3. **Install**: Tap **Install** and wait for Android package verification.
4. **Launch**: Open **PhaseBound** from your app drawer.

### Confirmed Hardware Testing
- **Motorola Edge 60**: Verified on physical hardware (Android 15/16 preview, 6.7" 144Hz pOLED display, 2712×1220 landscape). Flawless 60/144Hz synchronization, responsive touch buffering, and zero frame stutter.

---

## 🧪 Automated Testing & Verification

PhaseBound incorporates over **40 automated test suites** in `tests/`, verified via Godot's headless engine runner:

- `test_player_dimensions_and_collisions_runner.tscn`: Validates player scale ($1.458\times$), collision box invariants ($24\times 48\text{ px}$), and ground alignment.
- `test_ui_polish_and_celebration_runner.tscn`: Verifies phase rules, modal tabs, pause menus, and the 7-case personal best celebration matrix.
- `test_ui_persistence_runner.tscn`: Ensures volume settings, high score persistence, and pause freezing remain rock solid.
- `test_ui_input_bugs_runner.tscn`: Guards against pause button click-throughs, touchscreen ghost inputs, and game over mouse hijacking.
- `qa_runtime_audit_runner.tscn`: Complete end-to-end simulation covering all menus, all 5 campaign worlds, and endless procedural generation.

---

## 🗺 Feature Roadmap

### Implemented Features (v1.0.0 Release)
- [x] Grounded-only gravity flipping with atomic polarity phase-switching.
- [x] Authoritative 30-level campaign across 5 themed sectors with 3-star directives.
- [x] Endless Mode with Quantum Singularity cycles and dynamic speed scaling.
- [x] Personal Best Celebration system with independent score and distance banners.
- [x] 4 tactical power-ups: Phase Shield, Energy Magnet, Chrono Slow, and Score Multiplier.
- [x] 2 collectible classes: Phase-attuned Energy Shards and rare Phase Cores.
- [x] Cosmetic Wardrobe system with custom cyber-runner skin shaders.
- [x] Polished 2-tab About & Tutorial modal with verified phase collision rules.
- [x] Android release export with adaptive launcher icons, custom splash, and sensor landscape lock.
- [x] Comprehensive 33+ headless automated test suite.

### Planned / Conceptual Ideas (Future Milestones)
- [ ] Online asynchronous ghost runs and global leaderboards.
- [ ] Daily seeded challenge runs with unique hazard modifiers.
- [ ] Community level editor with custom pattern export.
- [ ] Additional soundtrack stems and interactive audio synthesizers.

---

## 📄 Release & Verification Metadata

```text
Package Name:        com.phasebound.game
Version Name:        1.0.0
Version Code:        1
Min SDK:             24 (Android 7.0 Nougat)
Target SDK:          36 (Android 16)
Architecture:        arm64-v8a
Signature Schemes:   v2 (APK Signature Scheme v2), v3 (APK Signature Scheme v3)
APK File Size:       35,933,102 bytes (34.27 MB)
SHA-256 Checksum:    73fa45fd3b139191ed4b741b98553935ced3eb662019a5c04da03e9ba23ae0cc
Signing Certificate: CN=PhaseBound, OU=GameDev, O=PhaseBound, L=City, ST=State, C=US
Cert SHA-256:        57557fb48514075bbf32f54df1bba87d82e94c52c76f59b563aabb8a8d565407
```

---

## ⚖️ License & Attribution

PhaseBound game code and assets &copy; 2026. Built by **Nilay718** using **Godot Engine** (licensed under the MIT License).
