# search-window Specification

## Purpose

Defines the search window in the app: search as you type, search options and saved preferences, suggestions and validation, the results table, sorting, status bar, start-up and problem states, rebuild, focus and Quick Look.

## Requirements

### Requirement: Search as you type
The search window SHALL run the query in its search field about 40 milliseconds after the text last changed. Before each new search it SHALL cancel the pending one. Results from an older search SHALL NOT replace those of a newer one. Changing Match Path, Match Case, Match Whole Word or the result limit SHALL cancel and rerun the search at once.

#### Scenario: Typing quickly
- **WHEN** the person types `report` one letter at a time
- **THEN** the table shows results for `report`, never for an earlier prefix after a later one

### Requirement: Search options
The sliders button beside the search field, labelled `Search Options`, SHALL offer toggles for `Match Path`, `Match Case` and `Match Whole Word`, each off by default. Regular-expression mode SHALL always be off in the window; regular expressions use `regex:` or `rx:`.

#### Scenario: Regex through the query
- **WHEN** the person types `rx:^IMG_[0-9]+`
- **THEN** names starting with `IMG_` and digits match

### Requirement: Saved search preferences
The app SHALL save the three toggles, the sort key, the sort direction and the result limit as `pref.matchPath`, `pref.caseSensitive`, `pref.wholeWord`, `pref.sortKey`, `pref.ascending` and `pref.resultLimit`, and restore them at start-up.

#### Scenario: Options persist
- **WHEN** the person turns on Match Path and relaunches the app
- **THEN** Match Path is still on

### Requirement: Result limit
Settings > Search SHALL let the person set `Max results shown` from 100 to 10,000 in steps of 100, defaulting to 5,000. A saved value outside that range SHALL be clamped into it. The window SHALL show at most that many rows.

#### Scenario: Default limit
- **WHEN** a query matches 20,000 items and no limit was ever set
- **THEN** the table shows 5,000 rows

### Requirement: Filter suggestions
While the person types a word, the field SHALL show a `Filters and Operators` popover listing the matching entries from `in:`, `filetype:`, `name:`, `path:`, `regex:`, `size:`, `modified:`, `type:file`, `type:folder`, `limit:`, `AND`, `OR`, `XOR` and `NOT`, each with a short description. Entries SHALL be ordered by exact match, then prefix match, then substring match. Words containing `/` SHALL show no suggestions.

#### Scenario: Partial filter name
- **WHEN** the person types `file`
- **THEN** the popover lists `filetype:` and `type:file`, with `filetype:` first

### Requirement: Operator suggestions need an operand before them
`AND`, `OR` and `XOR` SHALL be hidden from suggestions where an operand is expected: at the start, after `(`, or after another operator.

#### Scenario: Start of query
- **WHEN** the person types `o` as the first word
- **THEN** `OR` is not suggested

### Requirement: Filter suggestions and completion
Tab, with the cursor at the end of the text, SHALL replace the current word with the first suggestion. An inserted operator or `type:` value SHALL be followed by a space; an inserted filter name ending in `:` SHALL not.

#### Scenario: Tab completion
- **WHEN** the text is `report fil` and the person presses Tab
- **THEN** the text becomes `report filetype:`

### Requirement: Validation feedback
When the query is invalid, the window SHALL show its validation message with a warning icon below the field, and the search SHALL return no results.

#### Scenario: Bad size value
- **WHEN** the person types `size:big`
- **THEN** the window shows `size: expects bytes such as >100mb or 1mb..1gb.`

### Requirement: Results table
The table SHALL have the columns Name (with a 16-point icon for the file type), Path, Size, Kind and Date Modified. Size SHALL show `--` for folders and a file-style byte count otherwise. Kind SHALL show `Folder`, `File` for no extension, the system description of the extension, or the extension in uppercase followed by ` File`. Date Modified SHALL use medium date and short time. Rows SHALL alternate background colours.

#### Scenario: Unknown extension
- **WHEN** a result is named `data.zzq` and macOS has no type for `zzq`
- **THEN** its Kind is `ZZQ File`

### Requirement: Sorting
Clicking a column header SHALL sort by that column, and clicking again SHALL reverse it. The View > Sort By menu and Settings > Search SHALL set the same sort key and direction. A sort change SHALL be saved and SHALL rerun the search.

#### Scenario: Sort by date
- **WHEN** the person clicks the Date Modified header
- **THEN** results are ordered by modification time and the choice is restored next launch

### Requirement: Selection survives refreshes
When results refresh, the selected row SHALL stay selected if a row with the same path is still present; otherwise the selection SHALL be cleared.

#### Scenario: Live refresh
- **WHEN** a new file appears in results while another row is selected
- **THEN** the same file stays selected

### Requirement: Status bar
The status bar SHALL show `Indexing… N files` with a spinner while a scan runs, or `N objects` otherwise, where N is the live record count, and SHALL show `M results` for the number of rows.

#### Scenario: Idle
- **WHEN** no scan runs, the index holds 1,234,567 records and 42 rows are shown
- **THEN** the status bar reads `1,234,567 objects` and `42 results`

### Requirement: Start-up and empty states
While the services are being checked, or while the first scan runs with no records and no results, the window SHALL show `Starting indexing service…` with `Preparing the first scan`. When the scope is selected folders with no folders and no scan runs, the window SHALL show `Choose folders to search` with a **Choose Folders…** button.

#### Scenario: New installation
- **WHEN** the app opens for the first time
- **THEN** the window offers **Choose Folders…** instead of results

### Requirement: Service problem banners
The window SHALL show a banner when the background services need approval (`Allow EverythingMac to run in the background.` with **Open Login Items**) or are not responding (`EverythingMac's background services aren't responding.` with **Retry**). It SHALL recheck the services when it appears and whenever the app becomes active.

#### Scenario: Services disabled in Login Items
- **WHEN** macOS reports the services as needing approval
- **THEN** the banner offers **Open Login Items**, which opens System Settings > General > Login Items & Extensions

#### Scenario: Not responding
- **WHEN** the services do not answer after recovery
- **THEN** the banner offers **Retry**, which checks them again

### Requirement: Access banners
The window SHALL show `Folder access is unavailable. Choose folders to search.` with **Open Settings** when status reports access unavailable, and `Some paths are unavailable. Review Settings > Scope.` when coverage lists unavailable paths.

#### Scenario: Denied path
- **WHEN** coverage lists a folder that failed with `EPERM`
- **THEN** the window shows `Some paths are unavailable. Review Settings > Scope.`

### Requirement: Rebuild from the menu
File > Rebuild Index (⌥⌘R) and Settings > General > **Rebuild Index Now** SHALL clear the visible results, show scanning, ask the indexer to rebuild and save, then rerun the search. Both SHALL be disabled while a scan runs or access is unavailable.

#### Scenario: Rebuild
- **WHEN** the person chooses File > Rebuild Index
- **THEN** the table empties, the status bar shows `Indexing…`, and results return after the scan

### Requirement: Keyboard focus
Edit > Find (⌘F) SHALL focus the search field of the frontmost search window and select its text. The field SHALL be focused when a window opens.

#### Scenario: Find
- **WHEN** the person presses ⌘F while the table has focus
- **THEN** the search field takes focus with its text selected

### Requirement: Quick Look
Space with no modifiers on a selected row, File > Quick Look (⌘Y) or the shortcut menu SHALL toggle a Quick Look preview of the selected item. While the preview is open, selecting another row SHALL preview that item. The preview SHALL close when its item leaves the results.

#### Scenario: Move through previews
- **WHEN** a preview is open and the person presses the down arrow
- **THEN** the preview shows the newly selected item
