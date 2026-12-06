# filesystem-scanning Specification

## Purpose

Defines what a full scan records and skips: item metadata, parallel scanning with atomic publication, progress, default and user exclusion rules, network and alias exclusions, and how scan failures are reported.

## Requirements

### Requirement: What a scan records
A scan SHALL record, for every included file and folder under the scope roots, its name, parent, size in bytes, modification time in whole seconds, and whether it is a folder. It SHALL NOT read file contents. Each root SHALL be recorded as a folder with size 0 and modification time 0. Symbolic links SHALL be recorded as files and never followed.

#### Scenario: Symbolic link to a folder
- **WHEN** a scope contains a symbolic link pointing at a folder
- **THEN** the link is indexed as a file and the target's contents are not scanned through it

### Requirement: Scans run off the index and publish atomically
A full scan SHALL run on parallel worker threads, at least 2 and otherwise one per active processor. While it runs, searches SHALL use the last published index and report `scanning` true. The finished index SHALL replace the old one in one step. Rebuild requests that arrive during a scan SHALL be merged into one follow-up scan.

#### Scenario: Search during a rebuild
- **WHEN** a rebuild is running and the person searches
- **THEN** results come from the previous complete index

#### Scenario: Several rebuild requests
- **WHEN** 3 rebuild requests arrive while a scan is running
- **THEN** exactly one more scan runs after the current one

### Requirement: Scan progress
The indexer SHALL post a progress notification with the current record count each time the count crosses a multiple of 50,000, and once more with the final count.

#### Scenario: Large scan
- **WHEN** a scan passes 100,000 records
- **THEN** progress notifications have been posted at 50,000 and 100,000

### Requirement: Default exclusions
By default the scan SHALL skip, at any depth, entries named `.git`, `.hg` or `.svn` (version-control folders) and `.Trash` or `.Trashes` (the Trash). It SHALL also skip `/private/var/folders` and `/System/Volumes/Data/private/var/folders` and everything beneath them. Hidden items, whose names start with `.`, SHALL be included by default. Name rules SHALL match files as well as folders.

#### Scenario: Trash
- **WHEN** a file is in `~/.Trash`
- **THEN** it is not indexed

#### Scenario: Hidden file
- **WHEN** `~/.zshrc` exists and the scope covers the home folder
- **THEN** it is indexed

### Requirement: Developer folders skipped anywhere
With developer folders excluded, which is the default, the scan SHALL skip entries named `node_modules`, `bower_components`, `.next`, `.nuxt`, `.svelte-kit`, `.astro`, `.angular`, `.turbo`, `.parcel-cache`, `.build`, `DerivedData`, `Pods`, `Carthage`, `.gradle`, `.cargo`, `.rustup`, `__pycache__`, `.pytest_cache`, `.mypy_cache`, `.tox`, `.eggs`, `venv`, `.venv`, `.terraform` or `.cache` at any depth.

#### Scenario: Dependency folder
- **WHEN** `~/Source/app/node_modules` exists
- **THEN** it and its contents are not indexed

### Requirement: Build folders skipped only in projects
With developer folders excluded, the scan SHALL skip entries named `build`, `dist`, `target`, `out`, `vendor` or `coverage` only inside a folder that also contains one of these project markers: `Cargo.toml`, `package.json`, `go.mod`, `pom.xml`, `build.gradle`, `build.gradle.kts`, `settings.gradle`, `settings.gradle.kts`, `CMakeLists.txt`, `Makefile`, `GNUmakefile`, `composer.json`, `Gemfile`, `pyproject.toml`, `setup.py`, `setup.cfg`, `tsconfig.json`, `Package.swift` or `.git`.

#### Scenario: Personal build folder
- **WHEN** `~/Documents/build` exists and `~/Documents` has no project marker
- **THEN** `~/Documents/build` is indexed

#### Scenario: Project build folder
- **WHEN** `~/Source/app/build` exists and `~/Source/app/package.json` exists
- **THEN** `~/Source/app/build` and its contents are not indexed

### Requirement: Exclude settings
Settings > Exclude SHALL offer toggles for developer folders, version-control folders, the Trash, and hidden files and folders. It SHALL also offer a list of excluded names (one per line, exact match) and a list of excluded file patterns (one per line). A file pattern with `*` or `?` SHALL be an anchored glob; one without SHALL be an exact name. Patterns SHALL ignore case and SHALL apply to files only.

#### Scenario: Exclude a name
- **WHEN** the person adds `Archive` to excluded names and applies
- **THEN** every entry named exactly `Archive`, and everything inside it, leaves the index

### Requirement: Volume settings
Settings > Volumes SHALL list local, non-hidden volumes. Turning one off, or adding a folder with **Add Folder…**, SHALL add its path as an excluded path prefix. The boot volume SHALL NOT be excludable.

#### Scenario: Boot volume
- **WHEN** the person opens Settings > Volumes
- **THEN** the `/` volume is shown as `(boot volume)` and its toggle is disabled

### Requirement: Applying rules rebuilds the index
**Apply & Re-index** in Settings > Exclude or Settings > Volumes SHALL save the rules, rebuild the index and save the cache. It SHALL be disabled while a scan runs or access is unavailable.

#### Scenario: Exclude a file pattern
- **WHEN** the person adds `*.tmp` to excluded file patterns and applies
- **THEN** after the rebuild no file whose name ends in `.tmp` is indexed, ignoring case

#### Scenario: Pattern without wildcards
- **WHEN** the excluded file patterns contain `Thumbs.db`
- **THEN** a file named `thumbs.db` is skipped and a folder named `Thumbs.db` is indexed

#### Scenario: Exclude a volume
- **WHEN** the person turns off `/Volumes/Backup` in Settings > Volumes and applies
- **THEN** nothing under `/Volumes/Backup` is indexed

### Requirement: Saved rules survive upgrades
The indexer SHALL save rules in its preferences under `excludeRules`. Rules saved before a toggle existed SHALL load with developer folders, version-control folders and the Trash turned on and with no file patterns, keeping the saved names, path prefixes and hidden setting.

#### Scenario: Older saved rules
- **WHEN** saved rules lack the `excludeTrash` key
- **THEN** the Trash is excluded and the saved folder names are kept

### Requirement: Volume and alias exclusions
Every scan and live update SHALL also skip `/System/Volumes/Data`, `/System/Volumes/Preboot`, `/System/Volumes/VM`, `/System/Volumes/Update`, `/System/Volumes/xarts`, `/System/Volumes/iSCPreboot` and `/System/Volumes/Hardware`, so the Data volume appears only once at its canonical path. Before inspecting any path, the indexer SHALL check the cached kernel mount table without waiting on the network, and SHALL skip any path whose deepest mount is not local.

#### Scenario: Network share
- **WHEN** an SMB share is mounted at `/Volumes/Share` and the scope is all local volumes
- **THEN** nothing under `/Volumes/Share` is read or indexed

#### Scenario: No duplicate Data volume
- **WHEN** the scope is all local volumes
- **THEN** a file in the home folder appears once, under `/Users/...`, and never under `/System/Volumes/Data/Users/...`

### Requirement: Scan issues
A scan SHALL record the path and error code of each folder it cannot read and each entry it cannot inspect, keeping at most 100 issues per scan. A selected root whose device and inode no longer match SHALL be skipped and recorded with `ENOENT`. Paths that failed with `EACCES` or `EPERM` SHALL be removed from the published index.

#### Scenario: Unreadable folder
- **WHEN** a folder inside the scope returns `EACCES`
- **THEN** the scan continues, the folder and its contents are absent, and the issue is reported in coverage
