# index-cache Specification

## Purpose

Defines the on-disk index cache: location and permissions, binary format, compatibility checks, start-up replay, when and how it is saved, invalidation and compaction.

## Requirements

### Requirement: Cache location and permissions
The indexer SHALL store the index at `~/Library/Application Support/EverythingMac/index.idx`. The `EverythingMac` directory SHALL have mode `0700` and the cache file mode `0600`. The cache SHALL NOT be encrypted.

#### Scenario: Fresh cache
- **WHEN** the indexer writes its first cache
- **THEN** `index.idx` has mode `0600` and its directory has mode `0700`

### Requirement: Legacy directory migration
When `~/Library/Application Support/EverythingMac` does not exist and `~/Library/Application Support/Everything-Mac` (used through 0.9.0) does, the indexer SHALL move the old directory to the new name before using it.

#### Scenario: Upgrade from 0.9.0
- **WHEN** only the `Everything-Mac` directory exists
- **THEN** it is renamed to `EverythingMac` and its cache is reused if compatible

### Requirement: Cache format
The cache SHALL start with the 4 bytes `EMC4`, then the last applied FSEvents event ID (8 bytes), the scope and rules fingerprint (8 bytes), a 4-byte length, that many bytes of JSON listing unavailable paths with error codes, and then the binary record store, which starts with `EMS1`. Deleted records SHALL NOT be written. A file with any other magic, a short header or a length past the end of the file SHALL be rejected. Any change to this layout SHALL use a new magic value.

#### Scenario: Older format
- **WHEN** the cache starts with `EMC3`
- **THEN** it is not loaded and the indexer runs a full scan

### Requirement: Cache compatibility
At start-up the indexer SHALL load the cache only if its fingerprint equals the current one. The fingerprint SHALL be a stable FNV-1a hash of the scope (mode, roots, and each root's device and inode) and the exclusion rules (all toggles, folder names, path prefixes in order, and file patterns in order). A rejected cache SHALL trigger a full scan and a new save.

#### Scenario: Rules changed while stopped
- **WHEN** the saved fingerprint was made with the Trash excluded and the current rules include the Trash
- **THEN** the cache is ignored and the index is rebuilt

### Requirement: Start from cache and replay
When the cache is compatible, the indexer SHALL publish it as the index, restore its unavailable-path list, and start the event stream from its saved event ID, so changes made while the service was stopped are applied.

#### Scenario: File created while the Mac was off
- **WHEN** a file was created in the scope while the indexer was not running
- **THEN** after start-up it appears in results without a full scan

### Requirement: When the cache is saved
The indexer SHALL save the cache after a start-up scan, after a rebuild request, after a rules change, after a scope change, after recovering an unavailable path, and every 600 seconds. It SHALL NOT save before an index has been published, while access is disabled, or while another save is running.

#### Scenario: Periodic save
- **WHEN** the indexer has run for 10 minutes
- **THEN** the cache has been written at least once with the current checkpoint

### Requirement: Safe writes
A save SHALL serialise a snapshot of the index away from the indexer's main work, write it to a staging file named `index.<UUID>.staging` in the same directory, and then replace `index.idx`. If the scope changed, access was revoked or a path was removed for denied access while the write ran, the staging file SHALL be discarded. The staging file SHALL always be removed afterwards.

#### Scenario: Scope changes during a save
- **WHEN** the scope changes while a cache write is in progress
- **THEN** the staged file is deleted and `index.idx` is not replaced with old-scope data

### Requirement: Removing denied paths invalidates the cache
When a path is removed from the index because access was denied or its mount is not local, the indexer SHALL delete `index.idx`, so stale metadata for that path does not survive a restart.

#### Scenario: Denied subtree
- **WHEN** a folder is suppressed after an `EPERM` failure
- **THEN** `index.idx` is deleted until the next save

### Requirement: Compaction
Before saving, when deleted records number at least the larger of 100,000 and one tenth of all records, the indexer SHALL rebuild the in-memory index without them, rebuild its search index, clear cached results and notify clients.

#### Scenario: Many deletions
- **WHEN** an index of 500,000 records holds 120,000 deleted records at save time
- **THEN** the index is compacted before the cache is written

### Requirement: Index statistics in Settings
Settings > General > Index SHALL show the number of objects indexed, and the cache's size and last-saved time, or `not written yet` when no cache file exists. **Rebuild Index Now** SHALL be disabled while a scan runs.

#### Scenario: No cache yet
- **WHEN** `index.idx` does not exist
- **THEN** Settings shows `Cache` with the value `not written yet`

### Requirement: Contaminated caches are rebuilt
The indexer SHALL reject a cache that contains an entry for `/System/Volumes/Data`, because older builds indexed that alias as duplicates.

#### Scenario: Duplicate Data volume entries
- **WHEN** a cache holds entries under `/System/Volumes/Data`
- **THEN** it is not loaded and the index is rebuilt
