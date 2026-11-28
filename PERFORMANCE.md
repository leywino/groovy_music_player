# Performance

Groovy targets local libraries from a few hundred to tens of thousands of
tracks. This document records methodology, measured baselines and known limits.
Device numbers are not claimed without device evidence.

## Methodology

Repository benchmark:

```bash
flutter test --dart-define=BENCHMARK=true \
  test/performance/library_benchmark_test.dart
```

The benchmark creates an in-memory Drift database, inserts 10,000 tracks in one
batch, then measures:

- Batch insert.
- First 100-track page query.
- Album aggregation.
- Strict search with fuzzy fallback.
- Fuzzy-only typo query.

It runs in the Dart VM on the Linux development host, not on a phone. It
isolates database and query cost; it does not measure UI frame time, artwork
decode, audio startup or battery use.

## Baseline (2026-11-28, Linux host)

Library: 10,000 tracks, 400 artists, 900 albums, 12 genres.

| Operation | Result |
|---|---|
| Batch insert 10k tracks | 304 ms |
| First 100 tracks | 17 ms |
| 900 albums aggregation | 24 ms |
| Search `track 09999` | 90 ms |
| Typo search `trakc` | 114 ms |

Interpretation:

- Insert throughput is roughly 33k rows/s in memory; a real scan also parses
  metadata and artwork off the UI isolate, so full scans are slower.
- Reactive first-page queries are fast enough to drive list initialisation.
- Search includes a fuzzy fallback over a bounded 5,000-row projection when
  strict hits are scarce. That dominates the 90–114 ms figures. On-device
  results will be higher; the 300-result cap bounds UI work.
- Album aggregation scales with library size and remains in the tens of
  milliseconds at this scale.

## Budgets

These are engineering targets, not device measurements.

| Area | Target |
|---|---|
| Cold start to usable shell | < 2 s on a mid-range phone |
| First 100 songs after open | < 100 ms database time |
| Search keystroke to first results | < 150 ms at 10k tracks |
| Track change to audible playback | < 300 ms local file |
| Artwork decode at list size | no full-resolution decodes |
| Scroll | stable 60 fps on mid-range Android |
| Scan | no main-isolate metadata parsing |
| Memory | bounded image cache, no whole-library widget tree |

## Android device start-up (2026-11-28)

Device: A015, Android 17 (SDK 37), arm64-v8a, 51 indexed tracks. APK:
`app-release.apk` (67.7 MB, debug signing), installed over the debug build.

| Measurement | Result |
|---|---|
| Debug cold start (`am start -W`, 51 tracks) | 4,699 ms |
| Release cold start after install | 658 ms |
| Release cold starts, three repeats | 522 ms, 398 ms, 404 ms |
| Home at 130% system font | Rendered without overflow or clipping |

The release APK restored the previous queue and mini-player on every cold
start, so start-up includes persisted-session restore. These are single-device
wall-clock numbers from `am start -W`, not profiler frame timings. The debug
number is reported only to show why debug builds must not be used for
performance claims.

## Existing safeguards

- Drift indexes on album, artist, genre, folder, search fields and flags.
- Streaming queries and limits; no whole-library load in UI lists.
- Metadata parsing in isolates for directory scans (iOS and imports).
- Artwork files cached on disk; decoded image cache bounded in `main.dart`.
- Artwork requests downsample with `cacheWidth`.
- Search capped at 300 results and fuzzy projection at 5,000 rows.
- Playback history writes throttled to 5-second checkpoints.
- Playback persistence writes throttled to 3 seconds.

## Not yet measured

- Warm start and process-death timing across a larger library.
- Frame timings while scrolling a 10k library with artwork.
- Artwork cache hit/miss rates on device.
- Full and incremental scan durations on real storage.
- Background playback battery impact.
- iOS performance.
- Memory high-water mark on Android.

## Next steps

1. Run `flutter run --profile` on a mid-range Android device with 1k, 10k and
   50k-track libraries; capture DevTools frame charts and memory.
2. Time first list, search, artwork load and scan on device.
3. Fix any query plan missing an index using `EXPLAIN QUERY PLAN`.
4. Add a repeatable UI scroll benchmark where possible.
5. Re-run the repository benchmark on device-class hardware and record results
   here with device model and OS.
