# search-service Specification

## Purpose

Defines the XPC request path from clients through EverythingMacSearchService to EverythingMacIndexingService: operations, client roles, reply codes, admission limits, interactive and background searches, cancellation and liveness.

## Requirements

### Requirement: Request path
Clients SHALL reach the index only through the search service. The app and the command-line tool SHALL connect to the Mach service `com.everythingmac.search`, which forwards to the indexing service at `com.everythingmac.indexer`. Each accepted client connection SHALL get its own forwarding session and its own connection to the indexer.

#### Scenario: Two app windows share one session
- **WHEN** the app opens a second search window
- **THEN** both windows use the app's one connection to the search service

### Requirement: Reply envelopes
Requests and replies SHALL be JSON envelopes. A reply SHALL carry either a payload or an error message with one of these codes: `invalidQuery`, `permissionDenied`, `indexNotReady`, `cancelled`, `internalError`, `overloaded` or `serviceUnavailable`.

#### Scenario: Malformed request
- **WHEN** a client sends bytes that do not decode as a request
- **THEN** the search service replies with `Invalid service request` and code `invalidQuery`

### Requirement: Operations
The services SHALL support these operations: `status`, `ping`, `search`, `cancelSearch`, `rebuild`, `getRules`, `setRules`, `getScope`, `setScope`, `getAutomationAccess` and `setAutomationAccess`. The two automation operations SHALL be answered by the search service and never forwarded.

#### Scenario: Status
- **WHEN** a client sends `status`
- **THEN** the reply holds the live record count, the index revision, whether a scan is running, whether access is available, whether an index has been published, and the coverage

### Requirement: Client roles
The search service SHALL give a connection the app role when its signing identifier is `com.everythingmac.app` and the command-line role when it is `com.everythingmac.cli`. The command-line role SHALL be limited to `status`, `search` and `cancelSearch`. Any other operation from it, or any operation while command-line access is off, SHALL fail with `Command-line search access is disabled.` and code `permissionDenied`.

#### Scenario: CLI asks to rebuild
- **WHEN** a command-line connection sends `rebuild`
- **THEN** it receives code `permissionDenied` and the index is not rebuilt

### Requirement: Search priority comes from the caller's identity
The search service SHALL rewrite every forwarded search so that app searches are interactive and command-line searches are background, whatever the request says, and SHALL assign a request ID when none is given.

#### Scenario: CLI claims interactive priority
- **WHEN** a command-line search sets `supersedeExisting` to true
- **THEN** the indexer runs it as a background search

### Requirement: Search requests
A search request SHALL carry the query text, Match Path, case-insensitivity, Match Whole Word, regular-expression mode, sort key, sort direction and limit. The indexer SHALL reject a limit outside 1 to 10,000 with `Limit must be between 1 and 10000.` and code `invalidQuery`. It SHALL reject an invalid query with code `invalidQuery`.

#### Scenario: Limit too large
- **WHEN** a request asks for 20,000 results
- **THEN** it fails with `Limit must be between 1 and 10000.`

### Requirement: Search responses
Before any index is published, a search SHALL fail with `indexNotReady`. A response SHALL carry the records (ID, name, path, parent, size, modification time and folder flag), the effective limit, `truncated` and `scanning`.

#### Scenario: First scan still running
- **WHEN** a search arrives before the first scan has published an index
- **THEN** it fails with `The index is not ready.` and code `indexNotReady`

#### Scenario: Rebuild in progress
- **WHEN** a search arrives while a rebuild runs over an existing index
- **THEN** it succeeds against the old index with `scanning` true

### Requirement: Admission limits
Each service SHALL accept at most 32 client connections at a time and refuse more. The indexer SHALL allow at most 32 searches in flight across all connections, of which at most 2 may be background searches, and at most 8 active searches per connection. The search service SHALL hold at most 32 pending forwarded requests per connection. A request over a limit SHALL fail with code `overloaded`, except for interactive searches, which wait as described below.

#### Scenario: Third background search
- **WHEN** 2 command-line searches are running and a third arrives
- **THEN** the third fails with `Too many searches are in progress.` and code `overloaded`

### Requirement: Interactive searches supersede older ones
A new interactive search SHALL cancel every active search on its own connection. If no slot is free, the connection SHALL keep only the newest interactive search waiting, and an older waiting one SHALL be answered with `cancelled`. A waiting search SHALL start when a slot frees; freed slots SHALL be offered to connections in rotation. Reusing the ID of an active search SHALL fail with `Duplicate search request ID`.

#### Scenario: Fast typing
- **WHEN** the app sends searches for `r`, `re` and `rep` in quick succession
- **THEN** the searches for `r` and `re` end with `cancelled` and only `rep` returns results

### Requirement: Interactive searches reuse matches when only the sort changes
For interactive searches the indexer SHALL keep the matched IDs of the last query, keyed by its text and its four matching flags. A request that changes only the sort or limit SHALL re-sort those matches without searching again. Any index change SHALL discard them.

#### Scenario: Re-sort
- **WHEN** the person clicks the Size column after searching
- **THEN** the same matches come back sorted by size without a new scan

### Requirement: Background searches use snapshots
A background search SHALL run against a snapshot of the index taken when it starts, away from the indexer's main work, so interactive searches proceed meanwhile. If the scope changes or access is revoked before it finishes, it SHALL fail with `cancelled`.

#### Scenario: CLI search during typing
- **WHEN** a long command-line search is running and the person types in the window
- **THEN** the window's searches are answered without waiting for the command-line search

### Requirement: Cancellation is scoped to the connection
`cancelSearch` with a request ID SHALL cancel only that search on the same connection; without an ID it SHALL cancel all of that connection's searches. A cancelled search SHALL reply with `Search was cancelled.` and code `cancelled`. Closing a connection SHALL cancel all of its work. A request ID from another connection SHALL have no effect.

#### Scenario: Foreign request ID
- **WHEN** connection A sends `cancelSearch` with the ID of a search running on connection B
- **THEN** B's search continues

### Requirement: Liveness probe
`ping` SHALL be answered by the indexer immediately, without waiting for index work, and SHALL bypass the search service's pending-request limit. The app SHALL treat a `status` request that has not answered after 3 seconds as failed only if a `ping` also fails within 2 seconds.

#### Scenario: Long search holds the index
- **WHEN** a status request waits behind a long search but the indexer answers `ping`
- **THEN** the app keeps waiting and does not restart the services

### Requirement: Lost indexer connection
When the search service's connection to the indexer fails, it SHALL answer that request with `Index service unavailable` and code `serviceUnavailable`, drop the connection, and open a new one for the next request.

#### Scenario: Indexer restarted
- **WHEN** the indexer process exits and launchd restarts it
- **THEN** the next search through the same app connection reaches the new indexer

### Requirement: Rules and scope operations
`getRules` SHALL return the current exclusion rules. `setRules` SHALL save the given rules, rebuild the index and save the cache before replying. `getScope` SHALL return the scope mode and folders. `setScope` SHALL apply a scope update and return the new mode and folders.

#### Scenario: Rules change from Settings
- **WHEN** the app sends `setRules`
- **THEN** the reply arrives after the rebuild and cache save finish
