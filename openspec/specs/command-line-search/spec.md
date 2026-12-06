# command-line-search Specification

## Purpose

Defines the bundled `everythingmac` command-line tool: its opt-in access setting, command syntax, options, paths and JSON output, exit statuses and version output.

## Requirements

### Requirement: Bundled read-only tool
The app bundle SHALL contain the tool `Contents/MacOS/everythingmac`, signed with identifier `com.everythingmac.cli`. It SHALL connect only to the search service. It SHALL NOT start the app, register services or ask for Full Disk Access. It SHALL keep working after the app quits, as long as the services run.

#### Scenario: App not running
- **WHEN** the app has quit and the services are running
- **THEN** `everythingmac search -- report` returns results

### Requirement: Command-line access is off by default
Searches from the tool SHALL be refused until the person turns on **Allow command-line searches** in Settings > General. The search service SHALL check the setting for every command-line request and again before each reply is delivered.

#### Scenario: Default
- **WHEN** a fresh installation runs `everythingmac search -- report`
- **THEN** it exits with status 3 and prints `Command-line search access is disabled.` to stderr

### Requirement: Command-line access storage
The search service SHALL store the setting in `~/Library/Application Support/EverythingMac/automation-access` as `enabled` or `disabled` followed by a newline. It SHALL write a temporary file with mode `0600`, sync it to disk and rename it into place, in a `0700` directory owned by the user. Any other content, or a missing file, SHALL mean off.

#### Scenario: Corrupt file
- **WHEN** the file contains `yes`
- **THEN** command-line access is off

#### Scenario: Save fails
- **WHEN** turning the setting on fails to save
- **THEN** the toggle returns to off and Settings shows `Could not save command-line access.`

### Requirement: Turning access off cancels active searches
Turning command-line access off SHALL close every command-line forwarding connection, which cancels its indexer work, and SHALL answer its pending requests with `permissionDenied`. It SHALL wait for any reply already being delivered to finish. Output already delivered cannot be recalled.

#### Scenario: Disable during a search
- **WHEN** a command-line search is running and the person turns access off
- **THEN** the tool receives `Command-line search access is disabled.` and exits with status 3

### Requirement: Command syntax
The tool SHALL accept `everythingmac search [options] -- <query>`, `--help`, `help`, `search --help`, `--version` and `search --version`. Search SHALL take exactly one argument after `--`. The query SHALL be nonblank, contain no NUL byte and be at most 16 KiB of UTF-8, and SHALL be passed unchanged to the app's query parser. Options SHALL come before `--`.

#### Scenario: Two query arguments
- **WHEN** the person runs `everythingmac search -- annual report`
- **THEN** it exits with status 2 and prints ``Provide exactly one query after `--`.``

#### Scenario: Missing separator
- **WHEN** the person runs `everythingmac search report`
- **THEN** it exits with status 2 and prints ``Missing value for `report`.``

#### Scenario: Help works offline
- **WHEN** the services are not running and the person runs `everythingmac --help`
- **THEN** usage text is printed to stdout and the exit status is 0

### Requirement: Options
The tool SHALL accept:
- `--format paths|json`, default `paths`;
- `--null`, only with `--format paths`;
- `--limit N`, an integer from 1 to 10,000, default 1,000;
- `--timeout SECONDS`, finite, greater than 0 and at most 3,600, default 30;
- `--match-path`, `--case-sensitive` and `--whole-word`, each default off and independent of the app's preferences.
The tool SHALL always send regular-expression mode off and SHALL sort by name ascending, with ties broken by full path.

#### Scenario: Null with JSON
- **WHEN** the person runs `everythingmac search --format json --null -- x`
- **THEN** it exits with status 2 and prints `` `--null` requires `--format paths`. ``

#### Scenario: Limit out of range
- **WHEN** the person passes `--limit 0`
- **THEN** it exits with status 2 and prints `` `--limit` must be an integer from 1 to 10000. ``

### Requirement: Paths output
Paths format SHALL write each result's absolute path followed by a newline, or by a NUL byte with `--null`, including after the last path. No results SHALL produce empty output. Status and diagnostics SHALL go to stderr, never stdout.

#### Scenario: Zero results
- **WHEN** a query matches nothing
- **THEN** stdout is empty and the exit status is 0

### Requirement: JSON output
JSON format SHALL write one object with `schemaVersion` 1, `results`, `returnedCount`, `limit`, `truncated` and `scanning`. Each result SHALL have `path`, `name`, `isDirectory`, `sizeBytes` and `modifiedAt`. `modifiedAt` SHALL be a UTC RFC 3339 timestamp. `limit` SHALL be the smaller of `--limit` and the query's `limit:`.

#### Scenario: JSON shape
- **WHEN** the person runs `everythingmac search --format json -- 'filetype:pdf annual'`
- **THEN** stdout is one JSON object with `"schemaVersion":1` and each result's `modifiedAt` ends in `Z`

### Requirement: Unknown metadata in JSON
`sizeBytes` and `modifiedAt` SHALL be `null` for the record with ID 0, which is the first scope root. For every other record, a size of 0 or an epoch timestamp SHALL be reported as a real value.

#### Scenario: First root
- **WHEN** the query matches the first selected folder itself
- **THEN** its `sizeBytes` and `modifiedAt` are `null`

### Requirement: Exit status
The tool SHALL exit with 0 for a successful query, including zero or capped results, and 2 for invalid arguments or an invalid query. It SHALL exit with 3 when the service is unavailable or overloaded, the index is not ready, or access is denied. It SHALL exit with 4 after printing `Search timed out.` when the timeout passes, and 5 for an internal or protocol error or a failed write other than a closed pipe.

#### Scenario: Timeout
- **WHEN** a search takes longer than `--timeout 2`
- **THEN** the tool prints `Search timed out.`, cancels its request and exits with status 4

#### Scenario: Index not ready
- **WHEN** the first scan has not published an index
- **THEN** the tool exits with status 3 and prints `The index is not ready.`

#### Scenario: Closed pipe
- **WHEN** the output is piped to `head -1` and `head` exits early
- **THEN** the tool exits with status 0

### Requirement: Interruption and failure output
On SIGINT or SIGTERM the tool SHALL print `Search interrupted.` and exit with 130. On timeout or interruption it SHALL send `cancelSearch` for its request. On any failure it SHALL write nothing to stdout.

#### Scenario: Ctrl-C
- **WHEN** the person presses Ctrl-C during a search
- **THEN** the tool cancels its request on the service and exits with status 130

### Requirement: Version output
`--version` SHALL print `EverythingMac ` followed by the version string stamped into the app's `Info.plist` as `EverythingMacBuildVersion`, such as `0.12.0 (b4b1d130)`. Without that key it SHALL print the semantic version followed by `(revision unknown)`, and outside an app bundle `version unknown`.

#### Scenario: Release build
- **WHEN** the person runs `everythingmac --version` on a build from a clean commit
- **THEN** it prints the semantic version and the 8-character commit, with no `-dirty` suffix
