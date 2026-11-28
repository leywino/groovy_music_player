# Golden testing

Groovy uses Flutter golden tests to catch visual regressions across screens,
states and viewport sizes. Goldens are supplementary to widget, integration and
device testing; a matching image is not proof that a screen is usable.

## Architecture

```text
test/golden/
  fixtures/artwork/        deterministic album art (JPEG, committed)
  helpers/golden_harness.dart
  helpers/fixtures.dart    populated library, playlists and listening history
  screens_test.dart        full-screen goldens
  components_test.dart     reusable component and state goldens
  goldens/                 approved Linux baselines
```

`golden_harness.dart` provides:

- `loadGoldenFonts()`: loads bundled Sora and Inter files plus the Flutter
  Material Icons font. Missing icon fonts render as boxes, so icon loading is
  mandatory.
- `setViewport(...)`: sets logical viewport, device pixel ratio and text scale.
- `goldenApp(...)` / `goldenRoot(...)`: fixed theme, `ProviderScope` and a
  `RepaintBoundary` around the whole screen.
- `settleGolden(...)`: pumps animations and precaches mounted images at a fixed
  point in time.
- `expectGolden(...)`: compares against `goldens/<name>.png`.

`fixtures.dart` seeds a deterministic library with five artists, five albums,
fifteen tracks, artwork, favorites, ratings, play counts, a manual playlist, a
smart playlist and monthly listening history. No device APIs, permissions,
network or real music files are used.

Artwork is injected into `ArtworkStore` with `useMemoryImage()` so image
decoding is deterministic inside Flutter's fake-async test zone. File-image
loads started after pumping can hang in widget tests; memory images avoid that.

## Viewport matrix

`setViewport` interprets sizes as logical pixels and scales physical pixels by
the device pixel ratio.

| Profile | Logical size | Use |
|---|---|---|
| Compact phone | 360 × 800 | Home light, narrow layouts |
| Standard phone | 393 × 852 | Default for screens and components |
| Large phone | 430 × 932 | Insights |
| Tablet | 800 × 1280 | Two-column song list and wide layouts |

Text scaling is tested at 1.3× on Home. Dark and light themes are covered where
the screen supports both. The full Cartesian product is deliberately avoided;
risk-based variants are preferred.

## Coverage

Current baselines (34):

- Onboarding, home dark, home light compact, home at 1.3× text.
- Library, songs, albums, artists, genres, folders, playlists.
- Album detail, artist detail, Now Playing, Now Playing without artwork.
- Queue sheet, lyrics, search results, search empty, insights, settings, theme.
- Equalizer unavailable state, track info, metadata editor, management.
- Smart playlist editor, home-section editor, tablet song list.
- Compact-height Now Playing (360 × 640) and queue sheet.
- Component track-tile states, empty/error/loading states, mini-player.
- Compact 360×640 Now Playing and queue sheet layouts.

Missing-artwork, empty data, zero history, permission messaging and
platform-limited states are intentionally represented.

## Running

```bash
# Compare against approved baselines
flutter test test/golden

# Update baselines only after reviewing every changed image
flutter test test/golden --update-goldens
```

Run the normal suite with `flutter test`; it includes golden tests.

## Reviewing failures

Flutter writes failures under `test/failures/` (master image, test image and
isolated diff). Inspect all three. Common legitimate causes are layout overflow,
font loading, image decoding, viewport or DPR changes, and theme token changes.

Rules:

1. Never run `--update-goldens` just to make CI green.
2. Inspect the rendered image, not only the diff.
3. Check clipping, ellipsis, contrast, alignment, touch-target sizes and
   hierarchy.
4. Regenerate only after the defect is understood and either fixed or accepted.
5. Commit updated baselines with the source change that caused them.

## CI

CI runs `flutter test`, which includes goldens, on Linux with Flutter 3.50.0.
On failure it uploads `test/failures/` as an artifact. CI never updates
baselines. Baselines are Linux-rendered; macOS and physical-device rendering
can differ slightly and is not used for comparison. Device screenshots remain a
separate manual review (see `VISUAL_QA.md`).

## Limitations

- Goldens prove pixel stability, not product quality or runtime correctness.
- Animations are sampled at fixed pump times; moving frames can still regress.
- The suite runs on a Linux host only; iOS rendering is unverified.
- Semantics, focus order and screen-reader behavior are not covered by pixels.
- Real permissions, notifications, lock-screen controls and background audio
  require device validation.
- Updating Flutter, fonts or icon assets can require deliberate baseline
  regeneration.
