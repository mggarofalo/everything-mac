# background-services Specification

## Purpose

Defines the two launch agents that run the search and indexing services: their registration, refresh and recovery, their status in Settings, and the observer that removes data when the app is deleted.

## Requirements

### Requirement: Two user launch agents
The app SHALL register two user launch agents with `SMAppService` from plists inside its bundle: `com.everythingmac.indexing-agent`, running `Contents/MacOS/EverythingMacIndexingService` with the Mach service `com.everythingmac.indexer`, and `com.everythingmac.search`, running `Contents/MacOS/EverythingMacSearchService` with the Mach service `com.everythingmac.search`. Both SHALL run at load, stay alive and run as background processes. Quitting the app SHALL NOT stop them.

#### Scenario: Window closed
- **WHEN** the person quits the app
- **THEN** both services keep running and the index stays current

### Requirement: Retired registrations are removed
At every launch the app SHALL unregister the main-app login item, the `com.everythingmac.loginhelper` login item, and the retired agents `com.everythingmac.indexer` and `com.everythingmac.indexing-service`.

#### Scenario: Upgrade from an old build
- **WHEN** an older build left the `com.everythingmac.indexer` agent registered
- **THEN** the next launch unregisters it

### Requirement: Registration at launch
At every launch the app SHALL register any current agent that is not registered. When the stored registration revision is below the current revision (6), or the app bundle's path, device or inode differ from those stored, it SHALL first unregister enabled agents so they re-register. It SHALL skip that refresh while an agent awaits the person's approval. It SHALL store the new revision and bundle identity only when every step succeeds.

#### Scenario: App replaced in place
- **WHEN** a new build replaces `/Applications/EverythingMac.app` and the app launches
- **THEN** both agents are unregistered and registered again, and the saved index is kept

#### Scenario: Awaiting approval
- **WHEN** an agent's status is "requires approval"
- **THEN** the app does not unregister anything and does not record the new revision

### Requirement: Recovery when the services do not answer
When the app cannot get a status reply after 3 attempts 0.2 seconds apart, it SHALL reset its connection, re-run registration and, if both agents are enabled, unregister and register them again to restart them, then retry status up to 5 times. If an agent needs approval the window SHALL show the background-approval banner; otherwise, if status still fails, the services-unavailable banner.

#### Scenario: Indexer hung
- **WHEN** the indexer stops answering `ping` and `status`
- **THEN** the app restarts both services and retries

### Requirement: Restart after a Full Disk Access change
When the person returns to the app after using **Open Settings** from the access banner, and status still reports access unavailable, the app SHALL restart both services and retry status up to 10 times.

#### Scenario: Grant added
- **WHEN** the person enables Full Disk Access and switches back to the app
- **THEN** the services restart so the indexer picks up the grant

### Requirement: Service status in Settings
Settings > General > Background services SHALL show each agent's state as `Running`, `Needs approval`, `Not installed`, `Not registered` or `Unavailable`, joined by ` / `.

#### Scenario: Both running
- **WHEN** both agents are enabled
- **THEN** Settings shows `Running / Running`

### Requirement: Removal observer
The indexing service SHALL start a separate observer process that watches the app bundle for delete, rename or revoke events and watches the indexing service for exit. About 2 seconds after an event, if a bundle with identifier `com.everythingmac.app` is again at the same path, the observer SHALL treat it as an upgrade. After a bundle event it SHALL then start a new observer from the replacement and exit; after a process exit it SHALL simply exit.

#### Scenario: Indexer restarts
- **WHEN** the indexing service exits and the app bundle is still in place
- **THEN** the observer exits without deleting anything

### Requirement: Removing the app removes its data
When the observer finds no EverythingMac bundle at the watched path, it SHALL delete `~/Library/Application Support/EverythingMac` and `~/Library/Application Support/Everything-Mac`, terminate running copies of the app, and unregister the current and retired agents.

#### Scenario: App moved to the Trash
- **WHEN** the person moves `EverythingMac.app` to the Trash
- **THEN** within a few seconds both services are unregistered and the index, scope and settings files are deleted

#### Scenario: In-place upgrade
- **WHEN** the installer swaps in a new `EverythingMac.app` at the same path
- **THEN** the index and settings are kept and a new observer watches the new bundle

#### Scenario: User-created symlink
- **WHEN** the app is removed and `~/.local/bin/everythingmac` links to it
- **THEN** the link is left in place
