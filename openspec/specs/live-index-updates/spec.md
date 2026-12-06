# live-index-updates Specification

## Purpose

Defines how the indexing service keeps the index current after a scan: FSEvents watching, event batching, per-event updates, full-rebuild triggers, retries, the durable event checkpoint, access recovery, the user-folder sweep and change notifications.

## Requirements

### Requirement: Changes are watched while the app is closed
The indexing service SHALL watch filesystem changes with FSEvents, using file-level events and a 0.3-second stream latency, whether or not the app is open. Paths under `/System/Volumes/Data` SHALL be mapped to their canonical `/` form before use. With no scope roots, nothing SHALL be watched.

#### Scenario: App closed
- **WHEN** the app is quit and a file is created in a selected folder
- **THEN** the indexer adds the file to the index

### Requirement: Watched paths
In selected-folders mode the indexer SHALL watch each selected root without the root-watch flag, so no ancestor outside the grant is opened. In all-local-volumes mode it SHALL watch `/`, `/System/Volumes/Data` and each real folder directly under `/Volumes` that is not a network mount, with the root-watch flag.

#### Scenario: External volume
- **WHEN** the scope is all local volumes and a file is created on `/Volumes/External`
- **THEN** the file appears in search results

### Requirement: Events are batched
The indexer SHALL collect events and process them about 0.5 seconds after the first event of a burst, removing duplicate paths. While processing it SHALL yield to searches at least every 64 folders. Events that arrive during processing SHALL be handled in the same or the next pass. Events delivered while a full scan runs SHALL be ignored, because the next stream replays them.

#### Scenario: Burst of writes
- **WHEN** 500 events for one folder arrive within 0.2 seconds
- **THEN** that folder is inspected once in the next pass

### Requirement: Structural changes re-read the parent folder
For a create, remove or rename inside the scope, the indexer SHALL re-read the parent folder one level and apply additions and removals. For an event with no item flags it SHALL re-read the reported folder one level. A new folder found by a re-read SHALL be scanned in full. An item whose type changed between file and folder SHALL be replaced. Removing a folder SHALL remove everything beneath it.

#### Scenario: New file
- **WHEN** `~/Desktop/notes.txt` is created
- **THEN** after the next pass it is returned by a search for `notes`

#### Scenario: Folder moved in
- **WHEN** a folder containing 200 files is moved into the scope
- **THEN** the folder and all 200 files are indexed

### Requirement: Metadata changes refresh one item
For a content, inode metadata, Finder info, extended-attribute or owner change, the indexer SHALL refresh that item's size and modification time without re-reading its folder.

#### Scenario: File grows
- **WHEN** an indexed file is appended to
- **THEN** its size and modification time in the index are updated

### Requirement: Subtree rescans and unchanged folders
For an event that asks for a subtree rescan, the indexer SHALL re-read the reported folder and every folder below it. Otherwise a folder re-read SHALL be skipped when the folder's modification time, in nanoseconds, equals the value seen at its last re-read.

#### Scenario: Coalesced events
- **WHEN** FSEvents reports that `~/Projects` must be rescanned below
- **THEN** `~/Projects` and every folder under it are re-read

#### Scenario: Repeated event with no change
- **WHEN** a second event arrives for a folder whose modification time has not changed since its last re-read
- **THEN** the folder is not read again

### Requirement: Full rebuild triggers
The indexer SHALL run a full rebuild when FSEvents reports dropped history or wrapped event IDs, when a mount or unmount occurs, when the watched root itself changes, when a create, remove or rename is reported for a scope root, or when a subtree rescan is requested at a volume root (`/`, `/System/Volumes/Data` or `/Volumes/<name>`).

#### Scenario: Dropped events
- **WHEN** FSEvents reports that the kernel dropped events
- **THEN** the indexer rebuilds the whole index

#### Scenario: Volume mounted
- **WHEN** a USB drive is mounted
- **THEN** the indexer rebuilds the whole index

### Requirement: Changes during a scan are replayed
Before a full scan, the indexer SHALL record the current FSEvents event ID and stop the stream. After publishing the new index it SHALL start a new stream from that recorded ID, so changes made during the scan are applied.

#### Scenario: File created mid-scan
- **WHEN** a file is created while a rebuild is scanning
- **THEN** it is in the index shortly after the rebuild publishes

### Requirement: Failed inspections retry on their own timer
When a folder or item cannot be inspected for a reason other than not existing or denied access, the indexer SHALL keep the existing entries, invalidate cached search results, and retry that path later. The delay SHALL double with each attempt for that path, from 1 second to at most 60 seconds. New events for other paths SHALL be processed without waiting.

#### Scenario: Transient error
- **WHEN** reading a folder fails with `EIO`
- **THEN** its indexed children stay, and the folder is retried after 1, 2, 4 seconds and so on, up to 60 seconds apart

### Requirement: Denied access removes the path
When an inspection fails with `EACCES` or `EPERM`, the indexer SHALL remove that path and everything beneath it from the index and record it as unavailable.

#### Scenario: Permission revoked
- **WHEN** reading a watched folder fails with `EPERM`
- **THEN** the folder's items disappear from results and Settings > Scope lists it as `Access denied`

### Requirement: Durable checkpoint
The indexer SHALL advance the saved event ID only to the highest event whose changes have been applied. While any inspection is waiting to retry, the checkpoint SHALL NOT advance past it.

#### Scenario: Restart with a pending retry
- **WHEN** the indexer restarts while a folder inspection is waiting to retry
- **THEN** the replayed events include that folder's change

### Requirement: Root and mount checks during updates
Before applying a change, the indexer SHALL confirm that its path is on a local mount and that the selected root containing it still has its recorded device and inode. If either check fails, it SHALL remove that path or root from the index, record it as unavailable (`ENOTSUP` or `ENOENT`), and notify clients.

#### Scenario: Selected root deleted
- **WHEN** a selected folder is deleted
- **THEN** its items leave the index and the root is reported with `ENOENT`

### Requirement: Recovery of unavailable paths
About every 2 seconds the indexer SHALL check each path recorded as access-denied. When one is inside the scope, on a local mount, and can now be opened, it SHALL run a full rebuild and save the cache.

#### Scenario: Access granted later
- **WHEN** the person grants Full Disk Access and a denied folder becomes readable
- **THEN** within a few seconds the indexer rebuilds and the folder's items appear

### Requirement: User folder sweep
About every 2 seconds the indexer SHALL re-read one level of `~/Desktop`, `~/Documents` and `~/Downloads` when they are inside the scope, skipping a folder whose modification time has not changed. This covers iCloud Desktop and Documents folders, whose FSEvents can lag.

#### Scenario: iCloud Desktop file
- **WHEN** a file is added to an iCloud-synced Desktop and no event arrives
- **THEN** it appears in results within a few seconds

### Requirement: Monitor failure is visible and retried
If the event stream cannot start, the monitoring state SHALL be `retrying` and the indexer SHALL try again every 2 seconds from the last saved checkpoint. When it starts, the state SHALL be `live`. While the state is `retrying`, the search window SHALL show `Live filesystem updates are unavailable; the indexer is retrying.`

#### Scenario: Stream creation fails
- **WHEN** FSEvents refuses to start the stream
- **THEN** the window shows the retrying banner and the indexer keeps trying every 2 seconds

### Requirement: Clients are told about changes
After a pass that added, removed or replaced items, the indexer SHALL increment the index revision and post the `com.everythingmac.index-changed` distributed notification. A metadata-only change SHALL notify only when the changed item is in the most recent results or the most recent sort was by size or date. The app SHALL refresh its status and rerun the current search about 0.2 seconds after a notification.

#### Scenario: Visible result changes
- **WHEN** a file shown in the results is deleted
- **THEN** it disappears from the window without any action by the person
