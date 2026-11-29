# Groovy Music Player - Execution Plan for TODO.md

**Generated**: 2026-11-29
**Based on**: Codebase exploration and docs review (PERFORMANCE.md, QUALITY_AUDIT.md, ROADMAP.md, VISUAL_QA.md)

---

## Executive Summary

The project is in **Phase 10/11** (Release-quality hardening / Product experience overhaul) with:
- ✅ 132 tests passing, `flutter analyze` clean
- ✅ 38 golden tests passing
- ✅ Android debug/release APK builds (debug signing only)
- ✅ Physical Android device validated (A015, Android 17): playback, background, notifications, equalizer
- ⚠️ iOS build **unverified** (Linux host)
- ⚠️ No real release signing configured
- ⚠️ Accessibility: semantics exist but **no focus-order regression coverage**
- ⚠️ Performance: **in-memory benchmarks only**, no device profiling at 1k/10k/50k
- ⚠️ Contrast: unit-tested only, no automated checker on rendered screens

---

## Work Stream 1: Accessibility & Interaction Polish (P1)

**Owner**: Accessibility Agent  
**Scope**: Focus traversal, contrast measurement, screen readers, tap targets, settings IA, empty states

### Current State
| Area | Status | Evidence |
|------|--------|----------|
| Semantics | ✅ Implemented | Navigation tabs, cards, track rows, player controls, lyrics |
| Contrast (theme-level) | ✅ Unit tested | `test/accessibility_test.dart` validates WCAG AA for all 6 accents × 2 themes |
| Focus traversal | ❌ Missing | No `FocusTraversalGroup`, `FocusTraversalOrder`, `OrderedTraversalPolicy` |
| Screen reader | ⚠️ Partial | Labels exist; no cross-screen order validation |
| Tap targets (44px) | ⚠️ Partial | Mini player & track row tested only |
| Reduced motion | ✅ Implemented | `AppMotion.scale()` respects `MediaQuery.disableAnimations` |
| Settings IA | ❌ Not reviewed | Destructive/limited/data-loss actions not grouped |
| Empty states | ⚠️ Partial | Exist but not systematically audited |

### Work Items

#### 1.1 Focus Traversal Coverage
**Files to modify**:
- `lib/features/shell/app_shell.dart` - Navigation bar focus order
- `lib/features/home/home_screen.dart` - Section shelves, continue card
- `lib/features/library/library_screen.dart` - Category grid, group cards
- `lib/features/search/search_screen.dart` - Search field, filter chips, results
- `lib/features/player/now_playing_screen.dart` - Artwork, controls, action bar
- `lib/features/player/queue_sheet.dart` - Reorderable list, header actions
- `lib/features/player/lyrics_screen.dart` - Lyric lines, header actions
- `lib/features/settings/settings_screen.dart` - All sections, switches, sliders
- `lib/features/onboarding/onboarding_screen.dart` - PageView, action buttons

**Implementation**:
- Add `FocusTraversalGroup` to each major screen region
- Use `OrderedTraversalPolicy` with explicit `FocusTraversalOrder` values
- Ensure visual order = focus order (top-to-bottom, left-to-right)
- Add regression test in `test/accessibility_test.dart`

**Test**: `flutter test test/accessibility_test.dart` + manual Tab navigation on device

#### 1.2 Automated Contrast Measurement
**Tool**: `flutter_test` + custom contrast checker using `ColorScheme` + rendered widget analysis
**Files to add**:
- `test/accessibility/contrast_test.dart` - Screenshots each screen at light/dark + 6 accents, measures text/control contrast via pixel analysis

**Scope**: Home, Library, Search, Now Playing, Queue, Lyrics, Settings, Onboarding, Album/Artist detail, Playlists, Equalizer, Insights, Track Info

**Threshold**: WCAG AA (4.5:1 normal text, 3:1 large text/UI controls)

#### 1.3 Screen Reader & Keyboard/Switch Navigation
**Test scenarios** (manual on device + automated where possible):
- Android TalkBack: all primary flows (home → album → track → player → queue → lyrics → settings)
- iOS VoiceOver: **cannot test on Linux** - document as platform limitation
- Keyboard (Tab/Shift+Tab/Enter/Space/Arrows): focus visible, logical order
- Switch access: scan groups, select timing

**Test**: Document pass/fail per screen in `ACCESSIBILITY_AUDIT.md`

#### 1.4 Tap Targets & Focus Indicators
**Files to verify/modify**:
- `lib/core/widgets/groovy_interaction.dart` - `Pressable` minimumSize (already 44×44)
- `lib/core/widgets/common.dart` - `TrackTile`, `AlbumCard`, `ArtistAvatar`, `SectionHeader`
- `lib/features/player/mini_player.dart` - Control buttons
- `lib/features/settings/settings_screen.dart` - Switches, sliders, list tiles

**Action**: Add automated test for ALL interactive elements ≥ 44×44 dp

#### 1.5 Settings Information Architecture Review
**File**: `lib/features/settings/settings_screen.dart`
**Issues to address**:
- Group: Appearance | Playback | Library | Privacy & Data | About (current ✅)
- Destructive actions: "Clear listening history" → needs confirmation, separate section
- Platform-limited: Equalizer (iOS unavailable), ReplayGain (format-dependent) → clarify
- Data-loss: "Restore backup" merges, doesn't delete → clarify in subtitle

**Deliverable**: Updated settings screen with clearer grouping and action labels

#### 1.6 Empty States & First-Run Prompts Audit
**Files to review**:
- `lib/features/onboarding/onboarding_screen.dart` - 3 pages, skip/continue actions
- `lib/features/home/home_screen.dart` - `_EmptyHome` with scan/import
- `lib/features/library/library_screen.dart` - Empty collection states
- `lib/features/search/search_screen.dart` - `_Browse` with history, tips
- `lib/features/player/queue_sheet.dart` - Empty queue message
- `lib/features/player/lyrics_screen.dart` - No lyrics state
- `lib/core/widgets/common.dart` - `EmptyState`, `ErrorState` components

**Criteria**: Clear next action, concise copy, consistent visual hierarchy, accessibility labels

---

## Work Stream 2: Measure & Improve Performance (P1)

**Owner**: Performance Agent  
**Scope**: Device profiling (1k/10k/50k), scan timing, search, artwork cache, DB queries, image decoding, scroll profiling

### Current State
| Metric | Baseline | Status |
|--------|----------|--------|
| In-memory 10k insert | 304 ms | ✅ Measured (host) |
| In-memory first page | 17 ms | ✅ Measured (host) |
| In-memory album agg | 24 ms | ✅ Measured (host) |
| In-memory search | 90 ms | ✅ Measured (host) |
| In-memory fuzzy | 114 ms | ✅ Measured (host) |
| Release cold start (51 tracks) | 398-658 ms | ✅ Measured (A015) |
| Debug cold start | 4,699 ms | ✅ Measured (not representative) |
| 1k/10k/50k device scroll | — | ❌ Not measured |
| Scan duration (full/incremental) | — | ❌ Not measured |
| Search latency on device | — | ❌ Not measured |
| Artwork cache hit/miss | — | ❌ Not measured |
| Memory high-water mark | — | ❌ Not measured |
| Background battery use | — | ❌ Not measured |
| Warm start / process-death | — | ❌ Not measured |
| `EXPLAIN QUERY PLAN` | — | ❌ Not inspected |
| Image decode under scroll | — | ❌ Not checked |
| Reproducible scroll benchmark | — | ❌ Not defined |

### Work Items

#### 2.1 Device Profiling Infrastructure
**Prerequisites**:
- Physical Android device (A015, Android 17 available)
- Test libraries: 1k, 10k, 50k tracks (generate via script)
- `flutter run --profile` + DevTools

**Scripts to create**:
- `tool/gen_test_library.dart` - Generate test media files with metadata + artwork
- `tool/benchmark_runner.dart` - Automated scroll/profile capture

#### 2.2 Scroll Performance (1k/10k/50k)
**Procedure**:
1. Load library of N tracks with artwork
2. Open Songs/Albums/Artists/Search results/Queue
3. Scroll at 60fps target: fling, slow drag, rapid scroll
4. Capture DevTools frame charts (frame time, build, raster)
5. Record: 90th percentile frame time, jank count, memory delta

**Screens to profile**:
- `SongsScreen` (vertical list with artwork)
- `AlbumsScreen` (grid)
- `ArtistsScreen` (grid)
- `SearchScreen` results (horizontal shelves + vertical list)
- `QueueSheet` (reorderable, dismissible)

**Budget**: Stable 60 fps (≤ 16.6 ms/frame) on mid-range Android

#### 2.3 Scan Timing
**Measurements**:
- Full scan: cold (empty DB) + warm (existing library)
- Incremental scan: no changes, few changes, many changes
- First usable list: when first tracks appear in UI
- Background isolate CPU time

**Script**: `tool/scan_benchmark.dart` with `ScanController` instrumentation

#### 2.4 Search Latency
**Procedure**:
- Type-ahead: keystroke → first results
- Filters: All/Songs/Albums/Artists
- Corpus: 1k, 10k, 50k
- Measure: strict match, fuzzy fallback

**Budget**: < 150 ms at 10k tracks

#### 2.5 Artwork Cache Behavior
**Metrics**:
- Cache hit/miss rate during scroll
- Memory usage (decoded images)
- Disk cache size
- Eviction behavior under pressure

**Code to inspect**: `lib/core/artwork/artwork_store.dart`, `lib/core/widgets/artwork_view.dart` (`cacheWidth`)

#### 2.6 Database Query Plans
**Action**: Add `EXPLAIN QUERY PLAN` logging for slow queries
**Queries to inspect**:
- `library.watchTracks()` - paginated
- `library.watchAlbums()` - aggregation
- `library.search()` - strict + fuzzy
- `library.watchFavoriteTracks()`
- `history.dailyListening()`

**Files**: `lib/data/library_repository.dart`, `lib/data/history_repository.dart`

**Only add indexes where measured plans show bottlenecks**

#### 2.7 Image Decoding Under Rapid Scroll
**Check**:
- `ArtworkView` uses `cacheWidth = size * devicePixelRatio` ✅
- `filterQuality: FilterQuality.medium` ✅
- No full-resolution decodes in list views
- Bounded memory cache in `main.dart` (verify)

**Test**: Scroll 50k tracks rapidly, monitor `ImageCache` stats, memory

#### 2.8 Reproducible Scroll Benchmark
**Deliverable**: `test/performance/scroll_benchmark_test.dart`
- Uses `IntegrationTest` on device
- Fixed scroll distance, velocity, wait times
- Outputs: frame times, memory, cache stats
- Runs in CI on device farm (future) or manual

#### 2.9 Warm Start & Process-Death Restore
**Scenarios**:
- Small queue (10 tracks) vs large queue (500 tracks)
- Cold start vs warm start vs process-death (kill -9)
- Measure: time to interactive, time to audio, queue restore completeness

---

## Work Stream 3: Release Readiness (P2)

**Owner**: Release Agent  
**Scope**: Android signing, store assets, release checklist, version confirmation

### Current State
| Item | Status | Notes |
|------|--------|-------|
| Android debug APK | ✅ | Builds |
| Android release APK | ⚠️ | Debug signing fallback only |
| `key.properties` | ❌ | Not in repo (correct) |
| iOS build | ❌ | Linux host - cannot verify |
| Store screenshots | ❌ | Not produced |
| Listing copy | ❌ | Not written |
| Privacy policy link | ❌ | Not configured |
| App icon/feature graphics | ❌ | Logo exists, store sizes not generated |
| Release checklist | ❌ | Not created |
| Version/build number | ✅ | 3.1.0+10 in pubspec.yaml |
| Changelog | ✅ | CHANGELOG.md exists |

### Work Items

#### 3.1 Android Release Signing
**Files**: `android/app/build.gradle.kts`, `android/key.properties` (local only)
**Steps**:
1. Generate keystore: `keytool -genkey -v -keystore upload.keystore -alias upload -keyalg RSA -keysize 2048 -validity 10000`
2. Create `android/key.properties` (gitignored):
   ```
   storeFile=../upload.keystore
   storePassword=***
   keyAlias=upload
   keyPassword=***
   ```
3. Verify: `flutter build appbundle --release` → check `apksigner verify`
4. Document in `RELEASE_SIGNING.md` (credentials NOT in repo)

#### 3.2 Store Assets Generation
**Source**: `assets/images/`, `groovy-logo/`
**Required** (Google Play):
- App icon: 512×512 (hi-res), adaptive icon layers
- Feature graphic: 1024×500
- Screenshots: Phone (min 2, max 8), Tablet (min 1), Wear (if applicable)
- Privacy policy URL (hosted)

**Tool**: `tool/generate_store_assets.dart` using Flutter rendering or Figma export

#### 3.3 Release Checklist
**Create**: `RELEASE_CHECKLIST.md` covering:
- Backup/restore: versioned JSON, merge-safe, settings/queue/playlists/history/ratings
- Permissions: audio (media), storage (scoped), notification, foreground service
- Upgrades: schema v1 (no migration yet), settings migration, queue restore
- Missing media: `isMissing` flag, playlist recovery, UI for unavailable tracks
- Low storage: scan behavior, artwork cache pruning, DB vacuum
- Interrupted scans: resumable, cancellation-safe, no user-row deletion
- Playback recovery: force-stop, headset unplug, call interruption, sleep-timer expiry
- Platform limits documented: iOS equalizer, crossfade, metadata writing

#### 3.4 Version/Build Confirmation
**Verify**:
- `pubspec.yaml`: `version: 3.1.0+10` matches release candidate
- `CHANGELOG.md`: 3.1.0 entry complete
- Privacy policy & terms URLs configured in `AboutScreen`
- `android/app/build.gradle.kts`: `versionCode`, `versionName` from Flutter

---

## Work Stream 4: Cross-Cutting Verification & Evidence

**Owner**: Orchestrator (this agent)  
**Scope**: Coordination, integration testing, final evidence collection

### Deliverables
1. **Evidence Matrix** - Pass/fail for each TODO item with command output/logs
2. **ACCESSIBILITY_AUDIT.md** - Screen reader, focus order, contrast results
3. **PERFORMANCE.md** - Updated with device measurements (1k/10k/50k)
4. **RELEASE_CHECKLIST.md** - Completed with checkmarks
5. **RELEASE_SIGNING.md** - Signing procedure (credentials excluded)
6. **Store Assets Package** - Screenshots, icons, copy ready for upload

### Risk Register
| Risk | Likelihood | Impact | Mitigation |
|------|------------|--------|------------|
| iOS build fails | High | High | Document as known limitation; requires macOS |
| Bluetooth/headset unplug not testable | High | Medium | Document as protected system event limitation |
| Audio focus/call interruption not testable | High | Medium | Document; verified on A015 for background audio |
| Sleep-timer 15-min wait impractical | Medium | Low | Unit test covers scheduling/cancellation |
| 50k track library generation slow | Medium | Low | Generate incrementally; use smaller for iteration |
| Emulator crashes on Linux | High | N/A | Use physical device only |
| Release keystore lost | Low | Critical | Document backup procedure in RELEASE_SIGNING.md |

---

## Execution Order & Dependencies

```
Phase 1 (Week 1): Accessibility Foundation
├── 1.1 Focus traversal implementation
├── 1.2 Contrast measurement tooling
├── 1.4 Tap target verification
└── 1.6 Empty state audit
    ↓ (can parallelize 1.3, 1.5)
├── 1.3 Screen reader testing (device)
└── 1.5 Settings IA review

Phase 2 (Week 2): Performance Measurement
├── 2.1 Device profiling infrastructure + test library generation
├── 2.2 Scroll profiling (1k, 10k, 50k)
├── 2.3 Scan timing
├── 2.4 Search latency
├── 2.5 Artwork cache analysis
├── 2.6 DB query plans
├── 2.7 Image decode verification
├── 2.8 Scroll benchmark test
└── 2.9 Warm start / restore timing
    ↓ (depends on 2.1-2.9)
    └── Update PERFORMANCE.md with device data

Phase 3 (Week 3): Release Preparation
├── 3.1 Android release signing (requires keystore)
├── 3.2 Store asset generation
├── 3.3 Release checklist completion
└── 3.4 Version/build confirmation
    ↓ (depends on 3.1)
    └── Signed AAB + store assets package

Phase 4 (Week 3-4): Final Verification
├── Cross-stream integration test
├── Evidence matrix compilation
├── Documentation updates
└── Final sign-off
```

---

## Agent Coordination Protocol

### Accessibility Agent
- **Input**: Current codebase, `test/accessibility_test.dart`, `VISUAL_QA.md`
- **Output**: Modified widget files, new contrast test, updated accessibility test, `ACCESSIBILITY_AUDIT.md`
- **Handoff**: Focus order verified → Performance Agent can profile with correct semantics

### Performance Agent
- **Input**: `PERFORMANCE.md`, benchmark test, device (A015)
- **Output**: Device measurements, updated `PERFORMANCE.md`, scroll benchmark test
- **Handoff**: Performance budgets met → Release Agent can finalize

### Release Agent
- **Input**: `CHANGELOG.md`, `pubspec.yaml`, assets, signing credentials (external)
- **Output**: Signed AAB, store assets, `RELEASE_CHECKLIST.md`, `RELEASE_SIGNING.md`
- **Handoff**: All streams complete → Orchestrator compiles evidence

---

## Success Criteria (from TODO.md "Done when")

- [ ] Device and iOS gaps have recorded pass/fail evidence, failures resolved or documented
- [ ] Performance results measured against budgets in `PERFORMANCE.md` on representative hardware
- [ ] Accessibility checks pass for supported themes and primary flows
- [ ] Signed release candidate and complete store assets ready for review

---

## Next Actions (Immediate)

1. **Create test library generator** (`tool/gen_test_library.dart`) for 1k/10k/50k tracks
2. **Implement focus traversal** on 3-4 key screens to establish pattern
3. **Generate keystore** for Android release signing (external to repo)
4. **Create contrast measurement test** extending `accessibility_test.dart`
5. **Set up device profiling session** with A015 for baseline measurements

---

## File-Level Scope Summary

### Accessibility (WS1)
| File | Work Items |
|------|------------|
| `lib/features/shell/app_shell.dart` | 1.1 |
| `lib/features/home/home_screen.dart` | 1.1, 1.6 |
| `lib/features/library/library_screen.dart` | 1.1 |
| `lib/features/search/search_screen.dart` | 1.1, 1.6 |
| `lib/features/player/now_playing_screen.dart` | 1.1, 1.4 |
| `lib/features/player/queue_sheet.dart` | 1.1, 1.4, 1.6 |
| `lib/features/player/lyrics_screen.dart` | 1.1, 1.6 |
| `lib/features/settings/settings_screen.dart` | 1.1, 1.4, 1.5 |
| `lib/features/onboarding/onboarding_screen.dart` | 1.1, 1.6 |
| `lib/core/widgets/groovy_interaction.dart` | 1.4 |
| `lib/core/widgets/common.dart` | 1.4 |
| `test/accessibility_test.dart` | 1.1, 1.2, 1.4 |
| `test/accessibility/contrast_test.dart` (new) | 1.2 |

### Performance (WS2)
| File | Work Items |
|------|------------|
| `test/performance/library_benchmark_test.dart` | 2.1 (reference) |
| `test/performance/scroll_benchmark_test.dart` (new) | 2.8 |
| `tool/gen_test_library.dart` (new) | 2.1 |
| `tool/scan_benchmark.dart` (new) | 2.3 |
| `lib/data/library_repository.dart` | 2.6 |
| `lib/data/history_repository.dart` | 2.6 |
| `lib/core/artwork/artwork_store.dart` | 2.5 |
| `lib/core/widgets/artwork_view.dart` | 2.7 |
| `lib/main.dart` (image cache config) | 2.5, 2.7 |
| `PERFORMANCE.md` | 2.2-2.9 (output) |

### Release (WS3)
| File | Work Items |
|------|------------|
| `android/app/build.gradle.kts` | 3.1 |
| `android/key.properties` (local) | 3.1 |
| `assets/images/` | 3.2 |
| `groovy-logo/` | 3.2 |
| `tool/generate_store_assets.dart` (new) | 3.2 |
| `RELEASE_CHECKLIST.md` (new) | 3.3 |
| `RELEASE_SIGNING.md` (new) | 3.1 |
| `lib/features/settings/about_screen.dart` | 3.4 |
| `pubspec.yaml` | 3.4 |
| `CHANGELOG.md` | 3.4 |