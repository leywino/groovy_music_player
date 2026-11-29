# TODO: polish, performance, and release readiness

This list tracks the remaining work that will make Groovy feel finished and
reliable. Completed features and historical audit notes stay in `ROADMAP.md`,
`QUALITY_AUDIT.md`, and `PERFORMANCE.md`.

## P0 — Verify the current experience on devices

- [ ] Re-run the 3.1 experience on a physical Android device: mini-player on
  pushed screens, swipe-up expansion, artwork swipe, landscape, large text,
  safe areas, keyboard insets, and queue clear confirmation.
- [ ] Verify audio focus during an incoming call and other audio playback;
  verify Bluetooth/headset route changes and unplug pause behavior.
- [ ] Let the sleep timer expire on-device and verify playback stops and the
  UI reports the resulting state.
- [ ] Build and smoke-test iOS on macOS/Xcode, including library permission,
  scanning, playback, background audio, interruption handling, and restore.
- [ ] Run the integration test on a device and record device model, OS, build,
  steps, and outcome in `DEVICE_TESTING.md`.
- [ ] Replace the notification artwork app-private `file://` URI with a
  supported content URI, then verify artwork in SystemUI and lock-screen
  controls on-device.

## P1 — Accessibility and interaction polish

- [ ] Add focus traversal coverage for navigation, dialogs, sheets, queue,
  search results, and player controls; verify focus order follows visual order.
- [ ] Measure text and control contrast across light/dark themes and all accent
  colors; fix any combinations that miss WCAG AA targets.
- [ ] Check screen-reader output and keyboard/switch navigation on Android and
  VoiceOver on iOS, including empty, loading, error, and permission states.
- [ ] Verify tap targets, focus indicators, and reduced-motion behavior across
  every interactive screen.
- [ ] Review settings information architecture: group related controls and
  clarify destructive, platform-limited, and data-loss actions.
- [ ] Review empty states and first-run prompts for clear next actions, concise
  copy, and consistent visual hierarchy.

## P1 — Measure and improve performance

- [ ] Profile release builds with 1k, 10k, and 50k track libraries on a
  mid-range Android device; capture frame timings while scrolling songs,
  albums, search results, and queue with artwork enabled.
- [ ] Measure full/incremental scan duration, first usable list, search latency,
  artwork cache hit/miss, memory high-water mark, and background playback
  battery use. Record device and library details in `PERFORMANCE.md`.
- [ ] Measure warm start and process-death restore with small and large queues;
  keep cold-start and restore timings distinct.
- [ ] Inspect slow database operations with `EXPLAIN QUERY PLAN`; add indexes
  only where measured query plans show a real bottleneck.
- [ ] Check image decoding and cache behavior under rapid scrolling; confirm
  list views use appropriately sized artwork and memory remains bounded.
- [ ] Set a reproducible UI scroll/profile procedure and compare results after
  performance changes.

## P2 — Finish release readiness

- [ ] Configure real Android release signing outside source control and verify
  the release artifact is signed with the intended key.
- [ ] Produce store screenshots, listing copy, privacy links, and final app
  icon/feature graphics for supported storefronts.
- [ ] Complete a release checklist for backup/restore, permissions, upgrades,
  missing media, low storage, interrupted scans, and playback recovery.
- [ ] Confirm version/build number, changelog, privacy policy, and terms match
  the release candidate.

## Done when

- [ ] Device and iOS gaps above have recorded pass/fail evidence, with failures
  resolved or documented as explicit platform limitations.
- [ ] Performance results are measured against the budgets in `PERFORMANCE.md`
  on representative hardware, with regressions addressed.
- [ ] Accessibility checks pass for the supported themes and primary flows.
- [ ] A signed release candidate and complete store assets are ready for review.
