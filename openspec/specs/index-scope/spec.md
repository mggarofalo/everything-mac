# index-scope Specification

## Purpose

Defines which folders the index covers: selected folders or all local volumes, the default for new and upgraded installs, folder grants held by the indexing service, scope changes, root identity checks and coverage reporting.

## Requirements

### Requirement: Two scope modes
The index SHALL cover either selected folders or all local volumes. In selected-folders mode the roots SHALL be the selected folders. In all-local-volumes mode the only root SHALL be `/`. One scope SHALL govern scanning, live updates, the user-folder sweep, searches and cache compatibility.

#### Scenario: Selected folders
- **WHEN** the scope is selected folders `~/Documents` and `~/Projects`
- **THEN** only items under those two folders are indexed and returned

#### Scenario: All local volumes
- **WHEN** the scope is all local volumes
- **THEN** the scan starts at `/` and includes accessible local mounted volumes

### Requirement: Default scope
On first start, when no `scope.json` exists, the indexer SHALL use selected-folders mode with no folders. If an index cache `index.idx` already exists but `scope.json` does not, it SHALL use all-local-volumes mode, so upgrades keep their whole-volume scope.

#### Scenario: New installation
- **WHEN** the indexer starts with neither `scope.json` nor `index.idx`
- **THEN** the scope is selected folders with an empty folder list

#### Scenario: Upgrade from a whole-disk build
- **WHEN** the indexer starts with `index.idx` present and no `scope.json`
- **THEN** the scope is all local volumes

### Requirement: Choosing folders
The app SHALL let the person pick one or more folders in the native folder picker, from **Choose Folders…** in the empty search window or **Add Folders…** in Settings > Scope. A folder that is not on a local mount SHALL be refused with the message `Choose a folder on a local drive.`

#### Scenario: Several folders
- **WHEN** the person picks `~/Documents` and `~/Projects` in one picker
- **THEN** both are added to the scope

#### Scenario: Network share
- **WHEN** the person picks a folder on an SMB share
- **THEN** no scope change is sent and Settings shows `Choose a folder on a local drive.`

#### Scenario: Broad scope needs confirmation
- **WHEN** the person clicks **Index All Local Volumes…**
- **THEN** a dialog titled `Index accessible files on all local volumes?` asks for confirmation before the scope changes

### Requirement: Folder grants belong to the indexer
The app SHALL send an implicit bookmark for each chosen folder. The indexer SHALL resolve it, record the folder's canonical path, device and inode, and save its own read-only security-scoped bookmark. Bookmarks SHALL never be returned to clients.

#### Scenario: Grant survives the app quitting
- **WHEN** the person adds `~/Projects` and quits the app
- **THEN** the indexer keeps indexing and watching `~/Projects`

### Requirement: Scope updates
A scope update SHALL name the mode, the existing folders to keep, and new bookmarks to add. A kept folder that is not already in the scope SHALL make the update fail with `invalidQuery`. Adding a folder whose path is already present SHALL replace it. A folder nested inside another selected folder SHALL be dropped. Switching to all local volumes SHALL keep the folder list for a later switch back.

#### Scenario: Unknown kept folder
- **WHEN** an update asks to keep `/tmp/other`, which is not in the scope
- **THEN** it fails with code `invalidQuery` and the scope is unchanged

#### Scenario: Nested folder
- **WHEN** the scope holds `/Users/me/Documents` and the person adds `/Users/me/Documents/Taxes`
- **THEN** the scope roots stay `/Users/me/Documents`

#### Scenario: Remove a folder
- **WHEN** the person clicks **Remove** next to `~/Projects` in Settings > Scope
- **THEN** the update keeps every other folder and `~/Projects` leaves the index

### Requirement: Canonical paths
Scope paths SHALL be canonicalised. `/System/Volumes/Data/...` SHALL become `/...`, and `/var`, `/tmp` and `/etc` paths SHALL gain the `/private` prefix.

#### Scenario: Temporary folder
- **WHEN** the person selects `/tmp/work`
- **THEN** the scope root is `/private/tmp/work`

### Requirement: Scope changes rebuild from scratch
When the resolved scope or its settings change, the indexer SHALL stop live monitoring, clear the in-memory index, delete the cache file, invalidate in-flight scans, searches and cache writes, then scan the new roots and save a new cache. Searches started before the change SHALL NOT publish results from the old scope.

#### Scenario: Narrowing the scope
- **WHEN** a folder is removed while a search over it is running
- **THEN** that search's results are discarded and later searches never return items from the removed folder

### Requirement: Grant resolution and root identity
About every 2 seconds, and before each search, rebuild and scope request, the indexer SHALL resolve every saved folder. A folder SHALL be accepted only if its bookmark resolves to the same canonical path, device and inode that were recorded. A stale bookmark that still resolves to the same folder SHALL be refreshed and saved. A folder that fails SHALL be reported as an unavailable path with its error code and SHALL be left out of the scan.

#### Scenario: Folder replaced
- **WHEN** `~/Projects` is deleted and a new folder with the same name is created
- **THEN** `~/Projects` is reported unavailable, its items leave the index, and the person must reselect it

### Requirement: Scope file storage
The indexer SHALL store the scope in `~/Library/Application Support/EverythingMac/scope.json`, written through a staging file with mode `0600` and renamed into place, inside a directory with mode `0700`. If saving fails, the previous configuration SHALL remain in effect and the update SHALL fail.

#### Scenario: Saved permissions
- **WHEN** a scope update succeeds
- **THEN** `scope.json` exists with mode `0600`

### Requirement: Coverage reporting
The status response SHALL include the scope mode, the folder list, the unavailable paths with their error codes, and the live-monitoring state (`inactive`, `starting`, `live` or `retrying`). Settings > Scope SHALL list unavailable paths as `Access denied` (for `EACCES` or `EPERM`) or `Folder or metadata unavailable`, with **Open Privacy Settings** and **Retry Access and Rebuild** buttons.

#### Scenario: Denied folder
- **WHEN** scanning a selected folder fails with `EPERM`
- **THEN** Settings > Scope lists that path as `Access denied`

### Requirement: Status reports unreadable scope
The indexing service's `status` reply SHALL report access unavailable when the scope is in selected-folders mode, at least one folder is configured, and none of the configured folders resolves to a readable root. In every other case it SHALL report access available.

#### Scenario: Every selected folder unreadable
- **WHEN** selected-folders mode has two folders and both grants fail to resolve
- **THEN** status reports access unavailable

#### Scenario: Some folders readable
- **WHEN** selected-folders mode has two folders and one grant resolves
- **THEN** status reports access available and coverage lists the other folder as unavailable

#### Scenario: No folders chosen
- **WHEN** selected-folders mode has no folders
- **THEN** status reports access available

#### Scenario: Whole disk without Full Disk Access
- **WHEN** the scope is all local volumes and protected folders fail with `EPERM`
- **THEN** status reports access available and coverage lists those folders as unavailable
