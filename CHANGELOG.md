# Changelog

All notable changes to **Neon Shape-Merge (iOS — Pure Swift)** will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.0.0] - 2026-12-29

### Added
- **100% Pure Swift & SwiftUI iOS App** (`iOS 16+`) with zero external dependencies and zero bundled image, font, or audio assets.
- **Custom 2D Physics Engine** (`PhysicsEngine`): fixed-timestep (`1/120s`, 8 substeps) rigid-body circle solver with restitution, wall/floor friction, rolling angular velocity, squash-and-stretch deformation, merge flash, hitstop, screen shake, combo multipliers, Tier 10 **SUPERNOVA! (+10,000)**, and instant red-line overflow detection.
- **Procedural Neon Renderer** (`OrbRenderer` & `GameCanvasView`): SwiftUI `Canvas` / `GraphicsContext` rendering a reactive `12×15` cyber-grid with up to 4 merge shockwaves, 10-tier glowing neon orbs with rotating geometric glyphs, velocity-trailed particles, ghost landing trajectory, and the 10-tier Evolution Ring.
- **Procedural Audio & Haptics** (`AudioHapticService`): real-time `AVAudioEngine` PCM synthesizer for drop, swap, velocity-scaled collision clinks, ascending pentatonic merge chimes, sub-bass punches, Supernova chords, and Game Over tones paired with `UIImpactFeedbackGenerator` and `UISelectionFeedbackGenerator`.
- **Deterministic Daily Challenge** (`Xoshiro128`): `UInt32` PRNG seeded by UTC date (`YYYYMMDD`) matching the web version's exact drop sequence.
- **Live Global Network** (`NetworkService`): async/await `URLSession` client for Firebase Realtime Database providing Total Players count, Classic & Daily Top 5 leaderboards, Next Rival HUD tracker, username modal, and Live Merge Feed.
- **Local Persistence** (`StorageService`): `UserDefaults`-backed saving of Classic/Daily high scores, in-progress board state, username, player ID, and `SFX ON/OFF` preference.
- **Unit Test Suite** (`NeonShapeMergeTests`): `XCTest` coverage for `Xoshiro128` determinism, physics merging & combos, Supernova, Hold swap queue preservation, board serialization, and leaderboard parsing.
- **MIT License** (`LICENSE`).
