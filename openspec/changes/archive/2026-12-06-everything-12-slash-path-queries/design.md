## Context

The compact parser (`SlashCommandQueryParser` in IndexCore) builds a `Query.Plan` of ANDed term groups plus global filters (`directories`, `excludedTerms`, sizes, dates, kind). `/not X` is a global filter that excludes items whose full path matches `X`. The indexing service runs the plan.

## Decisions

- **Path term, not name term.** A filename cannot contain `/`, so a plain name term starting with `/` could only match with Match Path on, which is off by default. Treating the word as a full-path term makes a pasted path find results in the default configuration. It reuses the `/not` matching (`Glob.matches` against `store.path(of:)`), just with the opposite sense.
- **Global, like `/not`.** The new `Query.Plan.pathTerms` sits beside `excludedTerms` and is checked in the same `matchesPathFilters` refinement, so it narrows every `/or` alternative. Putting it inside a term group would need per-term path matching in the component-index and inherited-path hot paths; that is more code for no stated need.
- **Owner:** IndexCore, executed in EverythingMacIndexingService. No app, search-service or CLI change.

## Performance

A query that is only path terms has no positive name terms, so it takes the existing `filteredScan` path, which reconstructs each live record's path once, the same cost as `/not X` alone or `path:X` today. It stays cancellable through the existing per-4096-record checks. Combined with name terms or `/in`, the path terms only refine an already narrowed candidate set. No new memory is held.

## Testing

`swift test` in IndexCoreTests: parser tests for the plan, engine tests on a small `FileStore` for matching with Match Path off, alongside `/or`, and with `/not`; existing slash-command tests stay green. No installed-build check is needed because the change is pure query logic.

## Engine-internal term queries

The engine used to build per-term queries with `Query(text:)` (structured `path:`/text predicates, `/or` groups, Match Path backslash normalisation, regex literals), which re-ran the parser on already-parsed terms. With slash words now becoming path terms, a re-parsed `/Users` would lose its constraint and match everything. Internal per-term queries are therefore built with `Query(terms:)`, whose plan holds the terms literally and never re-parses them.
