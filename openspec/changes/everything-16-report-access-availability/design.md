## Decisions

- **Derived from resolved access, in the indexer.** `IndexActor` already holds `scopeSettings` (the configured mode and folders) and `scope` (the roots whose grants resolved in `IndexAccess.resolve()`). Status computes `accessAvailable` from those two values, so it follows the same 2-second grant refresh as coverage. No new probe, no filesystem call on the status path.
- **Remove the caller-supplied flag.** `serviceStatus(accessAvailable:)` defaulted to `true` and no production caller passed anything. The parameter is removed so the value cannot be stated by a caller and drift from the resolved scope again.

## Testing

`App/Tests/ServiceTests` (Xcode test target, `xcodebuild test`): an actor configured with selected folders that all fail reports `false`; empty folders, one readable folder, and whole-disk mode report `true`. The app's reaction to `false` already exists; seeing the banner on a real install needs a signed build, so a manual check waits for the owner's go.
