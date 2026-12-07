## 1. Report access availability

- [x] 1.1 Compute `accessAvailable` in `IndexActor.serviceStatus()` from the configured selected folders and the resolved roots; remove the caller-supplied parameter; tests in ServiceTests
- [x] 1.2 Run `swift test`, the ServiceTests target, and the Release app build
- [x] 1.3 Add a CHANGELOG entry
- [ ] 1.4 (Deferred: not run in the PR; needs the owner's go) Manual check on an installed build (waits for the owner's go before `./scripts/build-dev.sh`): move every selected folder away, open the window, and see `Folder access is unavailable. Choose folders to search.`
