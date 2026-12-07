## 1. Path terms in the compact syntax

- [x] 1.1 Add `pathTerms` to `Query.Plan` and count it in the filter checks; match each one against the full path in `matchesPathFilters`; with tests on a small store
- [x] 1.2 Make the compact parser turn an unknown `/word` into a path term instead of invalidating the query; update parser tests that expected the `Unknown command` message
- [x] 1.3 Run `swift test` and `./scripts/check-quality.sh`
- [x] 1.4 Add a CHANGELOG entry
