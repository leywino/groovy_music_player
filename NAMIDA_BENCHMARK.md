# Namida benchmark

Reference: [namidaco/namida](https://github.com/namidaco/namida), its public
README and documentation. Groovy is independently designed and shares no code,
assets or visual layout with Namida. Namida's licence does not permit
redistribution of the application under another name, so only publicly
documented capabilities were used as a product checklist.

Status vocabulary:

- **Complete and verified** — implemented and exercised by automated tests.
- **Insufficiently tested** — implemented, but only compile/automated checks
  exist; no device verification.
- **Partially implemented** — some user-facing capability exists with a known
  gap.
- **Missing** — no implementation.
- **Platform-limited** — cannot be provided on one or both target platforms.
- **Intentionally excluded** — outside Groovy's offline local-audio scope.

## Feature matrix

| Feature | Namida reference | Groovy status | Priority | Platform feasibility | Required work |
|---|---|---|---|---|---|
| Local audio indexing | Powerful taglib indexer | Complete and verified | — | Both | Maintain incremental scan tests |
| Incremental scanning | Yes | Complete and verified | — | Both | — |
| Scan cancellation safety | Not documented | Complete and verified | — | Both | — |
| Folder library | Yes | Complete and verified | — | Both | Add folder exclusions |
| Excluded folders | Yes | Missing | High | Both | Settings list + scan filtering |
| Artist separators | Configurable | Missing | Medium | Both | Tag splitting during index |
| Genre separators | Configurable | Missing | Medium | Both | Tag splitting during index |
| Duplicate prevention | Yes | Complete and verified | — | Both | — |
| Minimum file size/duration | Yes | Missing | Low | Both | Index filters |
| Missing/renamed file recovery | Partial | Complete and verified | — | Both | — |
| Tag editing | Yes | Partially implemented | High | Both | Device verification; more formats |
| Artwork extraction/cache | Yes | Complete and verified | — | Both | Folder artwork currently embedded-only |
| External folder artwork | Yes | Missing | High | Both | `cover.jpg`/`folder.jpg` discovery |
| Advanced sorting | Broad | Partially implemented | Medium | Both | Year, date added, rating, duration |
| Typo-tolerant search | Yes | Complete and verified | — | Both | — |
| Lyrics search | Yes | Missing | Low | Both | Index embedded lyrics |
| Queue persistence | Yes | Complete and verified | — | Both | — |
| Multiple saved queues | Named queues | Partially implemented | Medium | Both | Queue library |
| Home composition | Yes | Partially implemented | Medium | Both | Reorder/hide sections |
| Ratings | Yes | Partially implemented | High | Both | UI to set/see ratings everywhere |
| Moods/tags/languages | Yes | Missing | Low | Both | Optional metadata dimensions |
| Most played/stats | Yes | Complete and verified | — | Both | Year summary, devices |
| Waveform seekbar | Yes | Missing | Medium | Both | Extract/cache waveform, render |
| Widescreen player | Yes | Partially implemented | Low | Both | Landscape layout |
| Dynamic artwork colours | Yes | Complete and verified | — | Both | — |
| Custom wallpapers | Yes | Missing | Low | Both | Asset/photo backdrop |
| Visualizers/particles | Yes | Missing | Low | Both | Audio FFT bridge needed |
| Parametric equalizer | Yes, AutoEQ | Partially implemented | Medium | Android | Fixed-band EQ exists |
| Bass/virtualizer | Yes | Complete and verified | — | Android | Native effects attached |
| Reverb/8D/vocal remover | Yes | Missing | Low | Android | Additional AudioEffect bridge |
| Gapless playback | Yes | Complete and verified | — | Both | Encoded concatenated source |
| True overlapping crossfade | Yes, beat matching | Missing | Medium | Both | Two-player engine required |
| Play/pause fade | Yes | Complete and verified | — | Both | — |
| Skip silence | Yes | Missing | Low | Both | Engine/native support required |
| Speed control | Yes | Complete and verified | — | Both | — |
| Pitch control | Yes | Missing | Low | Both | Engine limitation |
| ReplayGain | Yes | Complete and verified | — | Both | — |
| Per-track gain/volume | Yes | Missing | Low | Both | Persistence + engine volume |
| Output device selection | Yes | Platform-limited | Low | Android | AudioManager routing bridge |
| Sleep timer | Yes | Complete and verified | — | Both | Add end-of-track mode |
| Bookmarks/chapters | Yes | Missing | Medium | Both | DB table, editor, seek list |
| Synced LRC lyrics | Yes | Missing | High | Both | Parser, screen, highlighting |
| Plain lyrics | Yes | Missing | High | Both | Parser, screen |
| Lyrics editing/offset | Yes | Missing | Low | Both | Editor |
| Local recommendations | "Smort"/Lost Memories | Missing | Medium | Both | Offline rediscovery queries |
| Smart playlists | Yes | Complete and verified | — | Both | More fields |
| Backup/restore | Local sync exists | Missing | High | Both | Versioned JSON export/import |
| M3U import/export | Yes | Complete and verified | — | Both | — |
| Global selection | Yes | Partially implemented | Medium | Both | Cross-screen selection controller |
| Swipe actions | Yes | Missing | Medium | Both | Dismissible queue/library rows |
| Play next/add to queue | Yes | Complete and verified | — | Both | — |
| Repeat N times | Yes | Missing | Low | Both | Queue repeat counter |
| Featured-artist extraction | Yes | Missing | Low | Both | Title parsing |
| Media notification | Yes | Insufficiently tested | Critical | Android | Device validation |
| Lock-screen controls | Yes | Insufficiently tested | Critical | iOS/Android | Device validation |
| Headphone/BT controls | Yes | Insufficiently tested | Critical | Both | Device validation |
| Audio interruptions | Yes | Insufficiently tested | Critical | Both | Device validation |
| Android Auto | Yes | Missing | Low | Android | Separate car-app module |
| Home-screen widgets | Yes | Missing | Low | Both | Native widget extensions |
| Status-bar lyrics | Yes | Platform-limited | Low | Android | Native notification ticker |
| Video/YouTube/streaming | Yes | Intentionally excluded | — | — | Local audio only |
| Cloud/server libraries | Yes | Intentionally excluded | — | — | Offline local only |
| Desktop features | Yes | Intentionally excluded | — | — | Android/iOS only |
| Scrobbling/imports | Last.fm/Spotify | Intentionally excluded | — | — | No accounts/network |
| Multi-device sync | LAN sync | Intentionally excluded | — | — | Privacy/local-first scope |

## Priority decisions

1. **Reliability before parity.** Notification, lock-screen, interruption and
   restoration paths need device evidence before they can be called verified.
2. **Lyrics, ratings and backup/restore** are the highest-value missing
   offline features; they use local data only.
3. **Folder artwork and excluded folders** close real library-management gaps.
4. **Waveform, bookmarks and offline rediscovery** are valuable but follow the
   correctness and visual-testing work.
5. True overlapping crossfade, pitch control and visualizers are engine-level
   projects. They are not exposed in the UI until implemented honestly.
6. Streaming, video, accounts, cloud libraries and desktop features remain out
   of scope by product definition.

## Implemented after this benchmark

This section is updated as work lands. See `ROADMAP.md` and `CHANGELOG.md` for
verification status.
