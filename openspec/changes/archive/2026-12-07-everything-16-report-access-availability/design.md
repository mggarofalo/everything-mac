## Decisions

- **Derived from resolved access, in the indexer.** `IndexActor` already holds `scopeSettings` (the configured mode and folders) and `scope` (the roots whose grants resolved in `IndexAccess.resolve()`). Status computes `accessAvailable` from those two values, so it follows the same 2-second grant refresh as coverage. No new probe, no filesystem call on the status path.
- **Remove the caller-supplied flag.** `serviceStatus(accessAvailable:)` defaulted to `true` and no production caller passed anything. The parameter is removed so the value cannot be stated by a caller and drift from the resolved scope again.

## Testing

`App/Tests/ServiceTests` (Xcode test target, `xcodebuild test`): an actor configured with selected folders that all fail reports `false`; empty folders, one readable folder, and whole-disk mode report `true`. The app's reaction to `false` already exists; seeing the banner on a real install needs a signed build, so a manual check waits for the owner's go.

## App code made reachable by this change

Before this change the app never received `false`, so three paths had never run:

- The access banner was set only by `refreshAccess()` (on appear, on activation, on Retry). `ContentView` now also follows `model.accessAvailable` between granted and denied, so losing or regaining every folder while the window is open updates the banner.
- `SearchClient`'s index-change callbacks were registered only by `bootstrap`, which does not run while access is unavailable. `AppModel` now registers them on its first status, so a folder that reappears wakes the app through `liveRefresh`.
- Settings > Scope's **Retry Access and Rebuild** called `rebuildIndex()`, which returns at once when access is unavailable. While denied it now asks the indexer to rebuild (which re-resolves grants) and adopts the returned status.

The AppModel tests (`EverythingMacAppModelTests`) cover the second and third with a scripted service; the first is a view binding on the same published value.
