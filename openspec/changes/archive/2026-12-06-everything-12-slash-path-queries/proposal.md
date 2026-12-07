## Why

A compact query that starts with `/` but is not one of the nine slash commands is rejected with `Unknown command /Users. Type / to see available commands.` Pasting a path such as `/Users` or `/Applications/Xcode` into the search box therefore returns nothing.

## What Changes

- In the compact syntax, only the nine known command names (`/filetype`, `/in`, `/limit`, `/modified`, `/not`, `/or`, `/regex`, `/size`, `/type`, any case) are commands. Every existing slash command keeps working unchanged.
- Any other word starting with `/` becomes a path term: it matches the item's full path, the same as `path:` in the structured syntax, whatever the Match Path setting. Like `/not` and `/in`, a path term applies to the whole query, including every `/or` alternative.
- The `Unknown command … Type / to see available commands.` validation message is removed.

Out of scope: whether the legacy slash-command syntax should stay at all (an open owner decision), the structured syntax (where a `/word` is already an ordinary text term), and plain terms that contain `/` but do not start with it.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `query-language`: the "Compact slash commands" requirement no longer invalidates unknown slash words; they become full-path terms.

## Impact

- Query syntax changes. Parser (`Sources/IndexCore/QueryParser.swift`), plan and engine filter (`Query.swift`, `QueryEngine.swift`), and tests change together. The app's search-field suggestions do not offer slash commands and the README does not document them, so neither changes. No validation message is added; one is removed.
- No compatibility boundary is touched: no cache layout, fingerprint, XPC shape, signing identifier or launch-agent change. Existing installs pick it up on upgrade with no migration.
