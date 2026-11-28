# Visual QA

Last review: 2026-11-28. Branch `main`.

## Evidence

Thirty-four golden baselines were rendered and inspected through labelled contact
sheets at phone and tablet sizes. Reviewed screens:

- Onboarding, home (dark, light, 1.3× text), library, songs, albums, artists.
- Genres, folders, playlists, album detail, artist detail.
- Now Playing (artwork and fallback), queue, lyrics, search results/empty.
- Insights (all-time), settings, theme, equalizer unavailable, track info.
- Metadata editor, library management, smart playlist editor, home sections,
  compact Now Playing/queue, tablet songs.
- Track-tile states, empty/error/skeleton states, mini-player.

Golden evidence lives in `test/golden/goldens/`. Contact sheets were review
artifacts in `/tmp/opencode` and are not committed.

Runtime screenshots were also captured on an A015 running Android 17 during
device validation: onboarding, home, album detail, Now Playing, queue,
equalizer, sleep timer, lyrics empty state and track information. Those images
live under `/tmp/opencode/device/` on the validation host and are not committed.
The host emulator still crashes before boot, and iOS cannot be built on Linux,
so no iOS runtime screenshot claim is made.

## Defects found and corrected

| Defect | Fix |
|---|---|
| Home album cards overflowed their shelf by 7 px | Shelf heights derive from artwork size and text scale |
| Library category cards overflowed by 1 px | Grid uses `mainAxisExtent` scaled by text size |
| Home shelves clipped at 1.3× text | Shelf height follows `MediaQuery.textScaler` |
| Album track numbers were blank unless playing | `PlayingIndicator` renders an index fallback |
| Artwork style previews all used the selected shape | `ArtworkView` accepts a style override |
| Smart playlist said “1 rules” | Shared `plural()` helper |
| Tablet song list remained one stretched column | Two-column grid above 760 logical px |
| Artwork missing from all goldens | Deterministic memory image path plus backdrop support |
| All-time insights chart was empty for older history | Monthly aggregation anchored at latest play |
| Track-info bitrate fixture read 1 kbps | Seed bitrate stored in bits per second |
| Metadata editor golden showed read-only state | Fixture tracks expose a file path |
| Equalizer presets showed 0 dB despite selecting a preset | Native bridge returns the real band levels |
| Track information showed a missing sample rate | Android MediaStore sample rate is queried and stored |

## Current assessment

The reviewed screens share consistent spacing, typography, artwork treatment,
color hierarchy and artwork-derived atmosphere. Light and dark themes preserve
contrast. Empty and error states are intentional rather than blank.

Remaining visual risks:

- Real-device safe areas, status/navigation bars, keyboard insets and gesture
  navigation are unverified.
- Landscape and foldable layouts are not covered; the app locks portrait mode.
- Screen-reader semantics and focus order are not visually testable.
- iOS typography and image rendering may differ from Linux baselines.
- Store screenshots and marketing assets are not produced.

## Next visual checks

1. Run the screen tour on a physical Android phone and an iPhone.
2. Capture Home, Library, album, artist, Now Playing, queue, search, insights
   and settings in light and dark themes.
3. Test compact height, keyboard-open search, bottom-sheet gestures and large
   text on device.
4. Verify dynamic artwork backgrounds remain readable over real photographs.
5. Record findings here with device, OS version and evidence paths.
