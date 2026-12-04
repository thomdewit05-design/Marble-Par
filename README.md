# Marble Par

Working title. A tilt-the-tray marble puzzle for iPhone, built in eight phases.

## Status

Phases 1 to 3 of 8 are done: the model and solver, a playable tray, and the
feel of wood and glass with sound and haptics.

- `MarblePar.xcodeproj` – the iPhone app (Xcode 16 or newer, iOS 17).
- `MarblePar/Model` – board, rules, solver, level generator. Pure Swift.
- `MarblePar/Scene` – the SpriteKit scene: drawing, animation, swipes.
- `MarblePar/UI` – the SwiftUI screens.
- `MarblePar/Services` – sound and haptics.
- `MarblePar/Resources` – String Catalog, assets and sounds.
- `Tools/make_sounds.py` – generates the placeholder sound effects.
- `Tests/MarbleParModelTests` – tests for the model.

## Running the app

Open `MarblePar.xcodeproj` in Xcode, pick your team under Signing &
Capabilities, change the bundle identifier, and run on an iPhone.

## Running the tests

On a Mac with Xcode:

```bash
swift test
```

Without a Mac, with Docker:

```bash
docker run --rm -v "$PWD":/src -w /src swift:6.0-noble swift test
```
