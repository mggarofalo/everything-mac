# Changelog

## Unreleased

- Show `Folder access is unavailable. Choose folders to search.` when none of your selected folders can be read (for example, all were moved, deleted or are on an unmounted drive). Previously the indexer always reported access as available. Whole-disk scope and partly readable selections keep searching and list unavailable paths in Settings > Scope.
- Search for a pasted path such as `/Users` or `/Applications/Xcode` instead of rejecting it as an unknown command. A word starting with `/` that is not a slash command now matches the full path, whatever the Match Path setting. All slash commands keep working.

## 0.12.0

- Start new installations with selected folders. Add or remove folders in Settings > Scope, or explicitly choose all accessible local volumes. Existing whole-volume installations retain their scope.
- Keep FSEvents updates running after the app closes and replay changes after restarting, using durable folder grants owned by the indexer.
- Replace Full Disk Access database probes with real filesystem access checks. Show unavailable paths and monitoring failures without blocking searches in accessible folders.
- Remove excluded or inaccessible paths from results and fence older searches and cache writes when scope or observed access changes. Preserve permission recovery across restarts.

## 0.11.1

- Show the installed version and source revision in Settings > General > Updates so you can confirm an update completed.

## 0.11.0

- Install or upgrade with a signed, notarized package that closes the app and background services automatically, preserves your index and settings, and reopens the app.
- Add Check for Updates to the application menu and optional automatic checks in General settings, using signed Sparkle feeds and the same installer.
- Ship universal Apple silicon and Intel builds.
- Keep installation brief with no license step, consistent typography, and clear authorization guidance. Preserve the MIT notice in the distributed files.

## 0.10.3

- Keep typed and externally supplied searches responsive during background index rebuilds by searching the last published snapshot.
- Process fresh filesystem events without waiting for unrelated failed-path retries, while retaining a safe replay checkpoint.

## 0.10.2

- Fix a crash when opening Settings after saving a global shortcut with a letter key.
- Stop recording after one shortcut so Settings keyboard commands work again.

## 0.10.1

- Fix the global shortcut recorder so clicking its displayed combination accepts a new shortcut.

## 0.10.0

- Preview selected search results with Quick Look using Space, ⌘Y, or the shortcut menu. The preview follows selection changes.
- Recover background services after replacing the app, and keep startup checks responsive without interrupting a busy search.
- Use Developer ID signing by default for local installs and preview DMGs, with an explicit override for development signing.
- Open search with a configurable global shortcut, an optional menu-bar item, a Shortcuts action, or an `everythingmac://search?q=` URL. Repeated URL requests reuse an existing search window.
- Bundle the `everythingmac` command-line tool with bounded results, deadlines, JSON and path output, cancellation, and explicit exit statuses.
- Keep command-line search access off by default. When enabled, access is limited to the signed CLI, which cannot change index rules or rebuild. Turning access off cancels outstanding command-line work.
- Isolate cancellation between clients and bound queued search work. Report invalid queries, permission denial, cancellation, overload, and index readiness explicitly.
- Show the source commit in About EverythingMac and CLI version output. Development builds use their exact source commit; release builds use the release commit on main. Modified source builds include a dirty marker.
- Verify bundled executable identities and signing teams during installation and DMG packaging.

## 0.9.7

- Keep Developer ID and notarization credentials in macOS Keychain, validate
  both before release builds, and verify the signing team after signing.
- Include the MIT license in release DMGs and document the local signing,
  notarization, and GitHub publication workflow.
- Sign the outer DMG before notarization so Gatekeeper can validate both the
  distribution container and its embedded application.

## 0.9.6

- Stop shipping two retired indexing-agent plists that could retain disabled
  Background Task Management records, claim the current indexer's Mach service,
  and leave the app connected to a dead endpoint after an upgrade.
- Unregister both retired records regardless of their reported service status.

## 0.9.5

- Make the Retry action repair and restart missing or stale background-service
  registrations after an upgrade, and continue migration if removing one
  obsolete registration fails.
- Distinguish a disabled Background Activity item from an unresponsive service
  and link directly to Login Items when user approval is required.

## 0.9.4

- Restore the single EverythingMac Full Disk Access entry shared by the app and
  indexer. A missing XPC response is now treated as service unavailability,
  rather than incorrectly displaying the Full Disk Access banner, and failed
  XPC connections are discarded so later status checks can reconnect.

## 0.9.3

- Package the indexing agent as a distinct background application so macOS can
  grant Full Disk Access to the process that actually scans files, and provide
  a Finder shortcut to that nested service from the permission banner.

## 0.9.2

- Restart the persistent indexing and search agents after Full Disk Access is
  granted, and align the banner instructions with the single `EverythingMac`
  entry shown by macOS.

## 0.9.1

- Keep search matching options exclusively in the configuration menu beside the
  search field instead of duplicating them in the View menu.
- Normalize the product name to `EverythingMac` in the window, generated menu
  labels, documentation, and cache path while migrating existing index data.

## 0.9.0

- Expand the core regression suite, enforce at least 95% line coverage, and cap
  production Swift cyclomatic complexity at 10.
- Rename the indexing executable to `EverythingMacIndexingService` for parity
  with `EverythingMacSearchService` while preserving its service and signing IDs.
- Add versioned drag-to-Applications DMG packaging with a functional local
  preview mode and a fail-closed Developer ID notarization path.
- Unregister the indexing and search agents and remove their cache when the app
  bundle is deleted, while preserving both across an in-place app upgrade.
- Show a loading panel while the indexer starts, then stream the live first-scan
  file count through the status bar while the app remains usable.
- Clear stale results and counts at the start of a forced rebuild, and prevent
  searches from repopulating the old snapshot before the new index is ready.
- Replace slash-command composition with colon filters and a Boolean expression
  grammar supporting implicit/explicit `AND`, `OR`, `XOR`, `NOT`, and parentheses.
- Add token-aware filter/operator completion and render uppercase Boolean operators
  as rounded pills while preserving plain-text editing and copy/paste.
- Plan conjunctions from their most selective directory or indexed predicate, so
  branch-local filters do not force whole-index scans.

## 0.7.1

- Make `/filetype` consume one comma-separated argument, so ordinary filename
  terms work before or after it without ambiguous parsing.
- Allow `/filetype` as an `/or` alternative and evaluate small `/in` subtrees
  directly instead of running every alternative across the whole index.
- Show concise inline errors for unknown, incomplete, or invalid slash commands.

## 0.7.0

- Add composable `/in`, `/size`, `/modified`, `/type`, `/limit`, `/not`, and
  `/or` search commands alongside `/filetype` and `/regex`.
- Complete slash commands after existing search text and show concise syntax help
  for every command in the search-field popover.
- Evaluate indexed text first and refine its candidates with cheap metadata filters;
  metadata-only searches scan the compact arrays without materializing every ID.

## 0.6.2

- Immediately cancel an in-flight service search when the query changes, so a
  full-scan regex cannot hold up the indexed query that replaces it.

## 0.6.1

- Show clickable command suggestions when the search field starts with `/`, with
  Tab completion once the typed prefix identifies one command.
- Fix slash commands bypassing the component index in the background service,
  which made installed filetype and regex searches far slower than core benchmarks.

## 0.6.0

- Add /filetype md and multi-extension searches such as /filetype doc docx.
- Add regular-expression search through /regex pattern or the persistent Regex option.
- Replace the search-field Match Path switch with a native sliders menu containing
  Match Path, Match Case, Match Whole Word, and Regular Expression.
- Seed common regex forms from mandatory literals in the trigram index and parallelize
  expressions that require a full scan.

## 0.5.2

- Delta-encode trigram posting IDs into a single byte arena, reducing the measured
  steady-state index cost from roughly 330 MB to 100 MB without regressing search latency.
- Build compressed postings with exact two-pass sizing so temporary Swift arrays do
  not erase the resident-memory savings.
- Preserve case-sensitive filename semantics when the component index supplies candidates.

## 0.5.1

- Add a compact component trigram index that narrows substring and Match Path searches before reconstructing paths.
- Cancel obsolete in-flight searches when a newer keystroke query arrives instead of letting whole-index work queue ahead of the final query.
- Treat both `/` and `\\` as path separators in Match Path queries.

## 0.5.0

- Split the app into a persistent indexing agent, a persistent search endpoint, and a disposable UI client. Quitting the UI leaves indexing and search available.
- Register both background agents with `SMAppService`, start them at login, and authenticate XPC clients by signing team and executable identity.

## 0.4.1

- Fix Match Path searches appearing frozen by matching plain terms through the parent hierarchy without rebuilding millions of full path strings.
- Quit immediately instead of blocking the main thread while the entire index cache is serialized; periodic cache writes now run off the search actor too.

## 0.4.0

- Keep the index complete by checkpointing only fully processed FSEvents and replaying changes made during rebuilds.
- Perform a full rebuild when FSEvents reports lost information at a volume root.
- Track mounted volumes dynamically and avoid crawling newly mounted network shares.
- Refresh file size, modification time, and file-versus-directory replacements from file-level events.
- Preserve selections by path and confirm every Move to Trash action.
- Wait for Full Disk Access before building or accepting the new cache format.
- Compact deleted records and protect the filename cache with owner-only permissions.
- Remove contributor-specific signing settings, enable hardened runtime, and exclude debug entitlements.
- Publish and run the IndexCore test suite.

All notable changes to EverythingMac are recorded here. The format is based on
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the project follows
[Semantic Versioning](https://semver.org/spec/v2.0.0.html) (`MAJOR.MINOR.PATCH`).

## [0.3.0] - 2026-06-24

### Added
- Menu bar commands. The File, Edit, View, and Help menus now drive search focus (⌘F), sorting, and index rebuild, and a new File ▸ Export writes the current results to a tab-separated file.
- Reworked Settings, split into General, Search, Exclude, and Volumes tabs — with live search preferences, index stats, launch-at-login, a rebuild button, and per-volume and per-folder exclusion controls.
- Match Case and Match Whole Word search options, plus a configurable result limit (it was a fixed 5,000 rows). These, along with the sort order, now persist across launches.
- Exclude the Trash by default (with a toggle), custom excluded folder names, and excluded file patterns such as `*.tmp` or `Thumbs.db`.

### Fixed
- New files in your home folder — Desktop, Documents, Downloads, and the rest — now appear instantly instead of lagging minutes behind. The app watches the macOS Data volume directly, and sweeps the iCloud-backed Desktop/Documents/Downloads folders that don't emit timely filesystem events.
- The window no longer locks up after a minute or so of use. A coalesced "rescan everything under here" filesystem event used to trigger a synchronous walk of the entire disk on the same thread as search, pegging a CPU core and freezing the UI. Deep rescans are now incremental and yield to your searches, and a whole-volume overflow no longer re-walks the whole disk.
- The same folder no longer appears twice — once under `/Users/…` and again under `/System/Volumes/Data/…`. Live indexing was missing an exclusion and could index the Data volume's internal firmlink alias as a duplicate. That's fixed, and any index already carrying these duplicates is detected and rebuilt clean automatically on the next launch.

## [0.2.2] - 2026-06-23

### Fixed
- High CPU during normal use. The live-update watcher re-read a whole directory on every filesystem event, and its per-entry "is this new?" check was a linear scan — so the diff was quadratic, and a big busy folder (like a browser cache) pegged a CPU core. The diff is now linear, and directories whose entries didn't change are skipped entirely (a directory-mtime check), so idle CPU drops to near zero while new, renamed, and deleted files are still picked up.

## [0.2.1] - 2026-06-23

### Fixed
- Indexing no longer hangs when a network share is mounted. The scan used to descend into SMB/NFS shares under `/Volumes` and stall on slow network reads (one mounted share with millions of files froze it indefinitely). Network volumes are now skipped — local volumes only.

## [0.2.0] - 2026-06-23

### Added
- Skip developer folders by default. `node_modules`, `Pods`, `DerivedData`, `.gradle`, `.cargo`, `__pycache__`, `.venv` and similar are left out of the index. Generic names like `build`, `dist`, and `target` are skipped only inside an actual project (a folder that also holds a `Cargo.toml`, `package.json`, `.git`, etc.), so a personal folder you happen to name "build" still shows up in search. Toggle in Settings.
- Skip version-control folders (`.git`, `.hg`, `.svn`) by default, on a separate toggle.

### Fixed
- Runaway CPU that climbed the longer the app stayed open. It no longer re-searches the whole index on every background file change — only when something it indexes actually changes.
- Live updates are more reliable: new files and bulk changes (a `git clone`, an `npm install`) are picked up without thrashing, and deep coalesced filesystem events are no longer missed.
- The on-disk index cache is rebuilt when the exclusion rules that shaped it change, instead of serving a stale index.
- The app now reports its real version (it was hardcoded to `1.0`).

## [0.1.0] - 2026-06-05

### Added
- First public release. Instant filename and folder search across every mounted volume, updating as you type. FSEvents-backed live index, a binary on-disk cache for instant restarts, and right-click actions (Open, Open With, Reveal in Finder, Copy Path/Name, Move to Trash).

[0.3.0]: https://github.com/alesloa/everything-mac/releases/tag/v0.3.0
[0.2.2]: https://github.com/alesloa/everything-mac/releases/tag/v0.2.2
[0.2.1]: https://github.com/alesloa/everything-mac/releases/tag/v0.2.1
[0.2.0]: https://github.com/alesloa/everything-mac/releases/tag/v0.2.0
[0.1.0]: https://github.com/alesloa/everything-mac/releases/tag/v0.1.0
