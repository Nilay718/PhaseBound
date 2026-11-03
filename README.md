# PhaseBound

[![Engine](https://img.shields.io/badge/Godot-4.7.2-478CBF?logo=godotengine&logoColor=white)](https://godotengine.org/)
[![Platform](https://img.shields.io/badge/Platform-Windows%20%7C%20Android-green)](#platform--device-support)
[![Architecture](https://img.shields.io/badge/Architecture-ARM64--v8a%20%7C%20x86__64-blue)](#technology-stack)
[![Status](https://img.shields.io/badge/Status-Release%20Candidate%20(v1.0.0)-brightgreen)](#project-status)

**PhaseBound** is a high-speed, precision 2D cyberpunk gravity runner built in **Godot 4.7.2**. Set in a neon-drenched metropolis fractured across twin quantum dimensions, players pilot an agile cyber-runner traversing floors and ceilings while instantaneously switching polarity between **Blue** and **Magenta** realities.

---

## Gameplay & Core Mechanics

- **Grounded-Only Gravity Flipping:** Reverses gravity between the floor beam ($Y=680$) and ceiling beam ($Y=40$). Traversal across the $592\text{ px}$ vertical corridor takes exactly $0.5833\text{ s}$ ($35\text{ ticks @ 60Hz}$). Mid-air double-flips are strictly rejected to ensure deliberate, rhythmic commitment.
- **Atomic Phase Shifting:** Flipping gravity atomically switches active dimension between Blue and Magenta.
- **Phase Hazards & Permeability:**
  - **Active Hazards:** Lethal energy pylons and barriers that destroy the runner on contact if attuned to the current phase.
  - **Ghost Hazards:** Passable holographic echoes when attuned to the opposite phase, allowing safe pass-through.
- **Defensive & Utility Power-Ups:**
  - **Shield Bubble:** Absorbs one lethal hazard hit and grants $0.8\text{ s}$ post-hit invulnerability with tactile fracture audio.
  - **Energy Magnet:** Attracts phase-aligned collectibles within a $600\text{ px}$ radius across all vertical lanes.
  - **Chrono Slow:** Smoothly slows game speed by $40\%$ while scaling hazard warning indicators to preserve spatial synchronization.
  - **Score Multiplier:** Stacks $2\times$ multipliers with visual chevron auras for high-score pursuit.
- **Collectibles:**
  - **Energy Shards:** Phase-attuned crystals scattered along flight corridors that fuel progression and shop unlocks.
  - **Phase Cores:** Highly prized navigation anomalies placed in challenging mid-air pockets, immune to magnetic pull.

---

## Controls

| Action | Desktop / Keyboard / Mouse | Android / Touchscreen |
| :--- | :--- | :--- |
| **Phase Flip** | `Spacebar` / `Up Arrow` / `Left Mouse Click` | **Tap Anywhere** on screen |
| **Pause Game** | `Escape` / `P` / UI Pause Button | **Pause Button** (top right) |
| **Menu Navigation** | Mouse Click / Keyboard Navigation | Direct Touch Tap |

*Note: Touch inputs feature automatic multi-touch debounce and a 100ms landing input buffer to ensure fluid responsiveness on mobile displays.*

---

## Campaign Worlds & Progression

The campaign features **30 deterministic, authored levels** across 5 themed worlds, each introducing distinct hazard behaviors:

1. **World 1 — Neon City (Levels 1–6):** Flow and fundamentals; introduces foundational gravity flips, single-phase hazard gates, and timing rhythm.
2. **World 2 — Reactor Zone (Levels 7–12):** Dynamic pulsing hazards; introduces dual-phase Reactor Gates that periodically oscillate polarity.
3. **World 3 — The Lost Sector (Levels 13–18):** Phase deception; introduces cloaked relic hazards that remain phase-neutral until the runner reaches proximity.
4. **World 4 — Void Dimension (Levels 19–24):** Staccato slalom and spatial instability; introduces Void Shift anomalies that warp polarity mid-flight.
5. **World 5 — Core Chamber (Levels 25–30):** The master symphony; combines all previous mechanics into demanding, high-cadence gauntlets.

### Objective Rating System (3 Stars per Level)
- **Star 1:** Reach the extraction breakthrough gate.
- **Star 2:** Complete the run without exceeding the strict level Flip Budget.
- **Star 3:** Beat the designated Par Time.

---

## Endless Mode

In addition to the authored campaign, PhaseBound includes an **Endless Mode**:
- Procedural pattern generation from curated chunk libraries.
- Dynamic difficulty scaling that smoothly accelerates scroll speed over distance traveled.
- **Quantum Singularity Cycles:** Timed transition zones with milestone announcements and temporary hazard clearance.
- High-score tracking for Best Score and Best Distance ($m$).

---

## Technology Stack

- **Game Engine:** Godot Engine v4.7.2 stable (`GL Compatibility` rendering backend for maximum mobile compatibility).
- **Architecture:** Target deployment on `arm64-v8a` (Android) and `x86_64` (Windows Desktop).
- **Styling & Shaders:** Custom GLSL shaders (`cyberpunk_runner.gdshader`) providing real-time phase recoloring, neon edge outlines, and hit flash effects.
- **Save System:** Local atomic schema-versioned save files (`phasebound_save.cfg`) featuring generation tracking, backup rotation, and automatic quarantine protection against corruption.

---

## Platform & Device Support

- **Android 7.0+ (API Level 24 to 36):**
  - Fully optimized for high-refresh, high-DPI modern Android devices (including the Motorola Edge 60).
  - Scaled player character ($1.458\times$ sprite increase) with invariant $24\times 48\text{ px}$ collision box for optimal visibility and fair hitboxes.
  - Seamless startup sequence: Android native splash screen transitions directly into the game without Godot splash screen interruption.
  - Complete adaptive launcher icons (`mipmap` densities `mdpi` through `xxxhdpi`) including Android 13+ Themed Icons.
- **Windows Desktop:** Full windowed and borderless fullscreen support with mouse and keyboard bindings.

---

## Automated Verification & Test Suite

The project includes over **40 automated test suites** (`tests/`) executable via Godot headless console:
- `test_player_dimensions_and_collisions_runner.tscn`: Validates player scale, foot placement, and collision invariants.
- `test_level_validator_runner.tscn`: Performs static validation on all 30 level data resources.
- `test_double_flip_runner.tscn`: Confirms grounded-only flip enforcement and input debounce.
- `test_shield_runner.tscn`: Verifies power-up lifecycle, absorption, and HUD updates.
- `qa_runtime_audit_runner.tscn`: Comprehensive end-to-end audit simulating menus, all 5 worlds, and endless mode.

---

## Feature Roadmap

### Implemented Features (Current Release)
- [x] Grounded-only gravity flipping with atomic phase switching.
- [x] Complete 30-level campaign across 5 distinct worlds with 3-star objectives.
- [x] Endless mode with dynamic scaling and Quantum Singularity transitions.
- [x] Power-up system: Shield, Energy Magnet, Chrono Slow, and Score Multiplier.
- [x] Cosmetic Wardrobe system with custom cyber-runner skin shaders.
- [x] Android release export with adaptive branding, signed release APK, and zero splash delays.
- [x] Local atomic versioned save persistence and automated QA test suite.

### Planned / Conceptual Ideas (Future Roadmap)
- [ ] Online asynchronous ghost runs and global leaderboards.
- [ ] Daily challenge seeded runs with unique modifier mutators.
- [ ] Community level editor with custom pattern export.
- [ ] Additional soundtrack stems and reactive audio synthesizers.

