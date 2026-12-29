# Neon Shape-Merge (iOS — Pure Swift)

A **100% pure Swift & SwiftUI** iOS mobile game ported from [Neon Shape-Merge](https://github.com/sabtain05/Neon-Shape-Merge) — zero external dependencies, zero image/font/audio assets.

## Features

- **100% Pure Swift & SwiftUI (iOS 16+)**: Built exclusively with `SwiftUI`, `AVFoundation`, `UIKit` haptics, and `Foundation` (`URLSession` + `UserDefaults`).
- **Custom 2D Physics Engine**: Fixed-timestep (`1/120s`, 8 substeps) rigid-body circle solver with restitution, wall/floor friction, rolling angular velocity, squash-and-stretch deformation, hitstop, screen shake, combo multipliers, Tier 10 **SUPERNOVA! (+10,000)**, and instant red-line overflow detection.
- **100% Procedural Neon Graphics**: SwiftUI `Canvas` + `GraphicsContext` rendering a reactive `12×15` cyber-grid with up to 4 merge shockwaves, 10-tier glowing neon orbs with rotating geometric glyphs, velocity-trailed particles, ghost landing trajectory, and the 10-tier Evolution Ring.
- **Procedural AVAudioEngine Synth & Haptics**: Real-time sine/triangle PCM synthesis (`AVAudioEngine`) for drop, swap, collision clinks, ascending pentatonic merge chimes, sub-bass punches, Supernova chords, and Game Over tones paired with `UIImpactFeedbackGenerator` & `UISelectionFeedbackGenerator`.
- **Deterministic Daily Challenge**: Exact `UInt32` `Xoshiro128` PRNG seeded by UTC date (`YYYYMMDD`) matching the web version's drop sequence.
- **Live Global Network**: Connects directly to the Neon Shape-Merge Firebase Realtime Database for live Total Players count, Classic & Daily Top 5 leaderboards, Next Rival tracker, and Live Merge Feed.

## Opening & Running in Xcode

1. Clone the repository:
   ```bash
   git clone https://github.com/sabtain05/Neon-Shape-Merge-Mobile.git
   ```
2. Open `Package.swift` in **Xcode 15+** (macOS) or **Swift Playgrounds** (iPad).
3. Select the **`NeonShapeMergeApp`** scheme and an iOS 16+ Simulator or iPhone, then press **⌘R** to run (or **⌘U** to run `NeonShapeMergeTests`).

---

*A Sabtain Ali production*
