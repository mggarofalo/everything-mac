## ADDED Requirements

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
