# connection-trust Specification

## Purpose

Defines which processes may connect to each service and which process may touch indexed files. It covers code-signature checks, allowed signing identifiers and the no-network rule for the services.

## Requirements

### Requirement: Signed peers only
Each XPC listener SHALL accept a connection only when the connecting process passes strict code-signature validation, its signing identifier is on the listener's allowed list, and its team identifier equals the listener's own team identifier. Running as the same user SHALL NOT be enough. A connection that fails any check SHALL be refused.

#### Scenario: Unsigned process
- **WHEN** an unsigned process running as the same user connects to `com.everythingmac.search`
- **THEN** the connection is refused

#### Scenario: Different team
- **WHEN** a process signed with identifier `com.everythingmac.app` by another team connects
- **THEN** the connection is refused

### Requirement: Allowed identifiers
The search service SHALL accept the identifiers `com.everythingmac.app` and `com.everythingmac.cli`. The indexing service SHALL accept only `EverythingMacSearchService`. The indexing service and the app SHALL both be signed with the identifier `com.everythingmac.app`, so one Full Disk Access grant for EverythingMac covers the indexer.

#### Scenario: App connects to the indexer directly
- **WHEN** the app opens a connection to `com.everythingmac.indexer`
- **THEN** the indexer refuses it, because only the search service may connect

### Requirement: Only the indexer touches indexed files
Filesystem scanning, cache access, index changes and query execution SHALL run only in the indexing service. The search service SHALL only authenticate, check roles and forward. The app SHALL perform only presentation and the file actions the person asks for.

#### Scenario: Search from the app
- **WHEN** the person searches
- **THEN** the query runs in the indexing service and the app receives only result records

### Requirement: No network use by the services
The indexing and search services SHALL NOT make network requests. The index, queries, usage data and diagnostics SHALL NOT leave the Mac.

#### Scenario: Update check
- **WHEN** an update check runs
- **THEN** only the app contacts GitHub, and no filename or query is sent
