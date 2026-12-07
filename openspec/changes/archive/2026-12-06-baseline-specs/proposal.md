# Proposal

## Why

EverythingMac has no specifications. Its behaviour is described only by the code, the tests, `README.md` and `SECURITY.md`. Future changes need a baseline to write OpenSpec deltas against, so a reviewer can tell an intended change from a regression.

## What Changes

- Adds 14 baseline capabilities that describe what the code does today, verified against the source and tests:
  - `query-language`, `search-matching`: query syntax and match rules.
  - `index-scope`, `filesystem-scanning`, `live-index-updates`, `index-cache`: what is indexed and how it stays current.
  - `search-service`, `connection-trust`: the XPC boundary between app, search service and indexer.
  - `command-line-search`: the bundled `everythingmac` tool and its opt-in.
  - `search-window`, `result-actions`, `search-entry-points`: the app's interface, file actions, URL scheme, Shortcuts action, global shortcut and menu bar entry.
  - `background-services`, `app-distribution`: launch agents, removal cleanup, the installer, updates and release builds.
- Every requirement is ADDED. Where the code looks wrong, the spec records what it does today; suspected bugs are listed in the pull request, not fixed here.
- Out of scope:
  - Any application code change.
  - The developer quality gate (`scripts/check-quality.sh`), CI and the macOS 14 compatibility check, which are tooling already described in `AGENTS.md`.
  - Internal acceleration structures such as the component postings index, which change speed but not results.
