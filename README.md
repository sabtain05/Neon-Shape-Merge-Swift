# Neon Shape-Merge Mobile (Flutter)

A zero-asset, 100% procedural 2D physics drop-and-merge mobile game built in **Flutter** for Android and iOS, ported from [Neon Shape-Merge](https://github.com/sabtain05/Neon-Shape-Merge).

## Features

- **Custom 2D Physics Engine**: Fixed-timestep (`1/120s`, 8 substeps) rigid-body circle solver with restitution, wall/floor friction, rolling angular velocity, squash-and-stretch deformation, hitstop, screen shake, and instant red-line overflow detection.
- **100% Procedural Neon Rendering**: Zero `.png`, `.ttf`, `.wav`, or `.mp3` assets. Reactive cyber-grid playfield with up to 4 simultaneous merge shockwaves, 10-tier glowing neon orbs with rotating geometric glyphs, velocity-trailed particles, and floating combo popups.
- **Daily Seeded Challenge**: Deterministic `Xoshiro128` PRNG seeded by UTC date (`YYYYMMDD`) matching the web version's exact drop sequence.
- **Tactical Controls & Local Persistence**: Touch drag-to-aim and release-to-drop, `HOLD` / swap slot, `NEXT` orb preview, ghost landing trajectory, 10-tier Evolution Ring ladder, and automatic persistence of high scores and in-progress games.
- **Live Global Network**: Connects directly to the Neon Shape-Merge Firebase Realtime Database for live Total Players count, Classic & Daily Top 5 leaderboards, Next Rival tracker, and Live Merge Feed.
- **Zero External Package Dependencies**: Pure Flutter + Dart SDK for instant, conflict-free builds on Android and iOS.

## Running Locally

```bash
flutter pub get
flutter run
```

## Building Release Binaries

```bash
# Android APK
flutter build apk --release

# Android App Bundle
flutter build appbundle --release

# iOS
flutter build ios --release
```

---

*A Sabtain Ali production*
