## Why

The indexing service always reports `accessAvailable: true` in its status reply, so the app's `Folder access is unavailable. Choose folders to search.` banner, the disabled Rebuild and scope Apply controls, and the service restart after a Full Disk Access change can never be reached.

## What Changes

- The indexer's `status` reply reports `accessAvailable: false` when the scope is in selected-folders mode, at least one folder is configured, and none of the configured folders resolves to a readable root (every grant failed: moved, deleted, revoked or unmounted).
- In every other case it reports `true`: an empty folder list (the app shows its "Choose folders to search" prompt instead), at least one folder readable, or whole-disk mode. In whole-disk mode, paths blocked by a missing Full Disk Access grant keep surfacing as unavailable paths in coverage and the `Some paths are unavailable. Review Settings > Scope.` banner, as release 0.12.0 intended, without blocking searches in readable folders.
- The owner chose this definition over restoring a Full Disk Access check in whole-disk mode.

Out of scope: the banner's **Open Settings** button still opens the Full Disk Access pane, which does not repair a moved or deleted folder grant; the app-side reaction to `false` (stop searching, disable Rebuild) is unchanged.

Query syntax does not change. No compatibility boundary changes: `ServiceStatus` already carries `accessAvailable`, so the XPC reply shape is unchanged and existing installs need no migration.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `index-scope`: adds a requirement that status reports access unavailable only when no configured selected folder is readable.

## Impact

`App/Sources/IndexActor.swift` (status), `App/ServiceSources/Indexing/IndexingServiceMain.swift` (caller), `App/Tests/ServiceTests`. Owned by EverythingMacIndexingService.
