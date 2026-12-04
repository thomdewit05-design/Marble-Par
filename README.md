# Marble Par

Working title. A tilt-the-tray marble puzzle for iPhone, built in eight phases.

## Status

Phase 1 of 8 is done: the model and the solver, without any screen.

- `MarblePar/Model` – board, rules, solver, level generator. Pure Swift.
- `Tests/MarbleParModelTests` – tests for all of the above.

## Running the tests

On a Mac with Xcode:

```bash
swift test
```

Without a Mac, with Docker:

```bash
docker run --rm -v "$PWD":/src -w /src swift:6.0-noble swift test
```
