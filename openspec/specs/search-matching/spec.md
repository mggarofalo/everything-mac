# search-matching Specification

## Purpose

Defines how a parsed query matches indexed items: substring and wildcard terms, Match Case, Match Whole Word, Match Path, file type, folder, kind, size, date and regular-expression filters, result sorting, limits and cancellation. Matching runs in the indexing service.

## Requirements

### Requirement: Substring and wildcard matching
A term without `*` or `?` SHALL match when it occurs anywhere in the text it is compared with. A term containing `*` or `?` SHALL be an anchored glob over the whole text, where `*` matches zero or more characters and `?` matches exactly one. Search SHALL NOT rank results or search file contents.

#### Scenario: Substring
- **WHEN** the query is `port` and an item is named `REPORT.PDF`
- **THEN** the item matches

#### Scenario: Anchored wildcard
- **WHEN** the query is `report*` and items are named `reportold.txt` and `old-report.txt`
- **THEN** only `reportold.txt` matches

### Requirement: Match Case
Matching SHALL ignore case by default. With Match Case on, names, paths, regular expressions and `in:` folder comparisons SHALL compare case exactly. Case folding SHALL apply to non-ASCII letters as well as ASCII.

#### Scenario: Default ignores case
- **WHEN** Match Case is off and the query is `résumé`
- **THEN** an item named `Résumé.txt` matches

#### Scenario: Exact case
- **WHEN** Match Case is on and the query is `RÉSUMÉ`
- **THEN** an item named `Résumé.txt` does not match

### Requirement: Match Whole Word
With Match Whole Word on, every plain term SHALL occur in the text bounded on each side by the text's edge or a character that is not a letter or digit. Terms containing `*` or `?` SHALL be unaffected.

#### Scenario: Whole word
- **WHEN** Match Whole Word is on and the query is `report`
- **THEN** `REPORT.PDF` matches and `reportold.txt` does not

#### Scenario: Wildcards ignore the option
- **WHEN** Match Whole Word is on and the query is `report*`
- **THEN** both `REPORT.PDF` and `reportold.txt` match

### Requirement: Match Path
With Match Path off, plain terms, `name:` values and regular expressions SHALL be compared with the item's name. With Match Path on, they SHALL be compared with the item's full path. A plain term with no `/`, `*` or `?` SHALL match an item when the term occurs in the item's name or in the name of any ancestor folder. A `path:` filter SHALL always compare with the full path. In Match Path mode and in `path:` values, `\` SHALL be treated as `/`.

#### Scenario: Ancestor component
- **WHEN** Match Path is on and the query is `Documents report`
- **THEN** an item at `/Users/me/Documents/2026/report.pdf` matches

#### Scenario: Backslash separator
- **WHEN** the query is `path:Archive\report`
- **THEN** an item at `/Docs/Archive/reportold.txt` matches

### Requirement: File type matching
A file type filter SHALL match an item whose extension equals one of the listed values, ignoring ASCII case. The extension SHALL be the characters after the last `.` in the name that is not the first character. Folders with an extension, such as `Mail.app`, SHALL match too.

#### Scenario: Hidden file has no extension
- **WHEN** the query is `filetype:gitignore`
- **THEN** an item named `.gitignore` does not match

#### Scenario: Case-insensitive extension
- **WHEN** the query is `filetype:pdf`
- **THEN** an item named `REPORT.PDF` matches

### Requirement: Folder filter
An `in:` filter SHALL match the named folder itself and every item beneath it. `in:/` SHALL match every item. The engine SHALL find the named folder by walking the index one path component at a time with exact, case-sensitive component names, whatever the Match Case setting. A folder that is not in the index SHALL produce no results.

#### Scenario: Folder and descendants
- **WHEN** the query is `in:/Docs`
- **THEN** `/Docs` and everything under it match

#### Scenario: Missing folder
- **WHEN** the query is `in:/missing report`
- **THEN** no results are returned

#### Scenario: Wrong case in folder name
- **WHEN** Match Case is off, the index holds `/Docs`, and the query is `in:/docs`
- **THEN** no results are returned

### Requirement: Kind, size and date filters
`type:file` SHALL match items that are not folders, and `type:folder` SHALL match folders. Size filters SHALL compare the size recorded at scan time in bytes. Date filters SHALL compare the recorded modification time in whole seconds.

#### Scenario: Files only
- **WHEN** the query is `type:file size:>15`
- **THEN** only files larger than 15 bytes match

### Requirement: Regular expressions
A regular expression SHALL match an item when it finds a match anywhere in the item's name, or in its full path when Match Path is on. It SHALL be case-insensitive unless Match Case is on.

#### Scenario: Anchored pattern
- **WHEN** the query is `rx:handoff\.md$`
- **THEN** an item named `handoff.md` matches and `handoff.md.bak` does not

### Requirement: Deleted items never match
Items removed from the index by live updates SHALL NOT appear in any result, including the result of an empty query.

#### Scenario: Item deleted after indexing
- **WHEN** a file is deleted and the live update has been applied
- **THEN** no query returns it

### Requirement: Sort keys
Results SHALL be sorted by one key, ascending or descending. `name` SHALL order by the name's bytes ignoring ASCII case, then by the full path's UTF-8 bytes. `path` SHALL use Finder-style localized comparison of the full path. `size` SHALL order by bytes and `mtime` by modification time. `kind` SHALL put folders first, then files grouped by extension ignoring ASCII case, then order by name.

#### Scenario: Kind order
- **WHEN** results include a folder, `b.txt` and `a.md`, sorted by kind ascending
- **THEN** the order is the folder, `a.md`, `b.txt`

### Requirement: Result order and limit
The service SHALL return at most the smaller of the request's limit and the query's `limit:` value. A response SHALL report `truncated` true only when more matches exist than were returned.

#### Scenario: Query limit lowers the request limit
- **WHEN** a request asks for 1,000 results and the query contains `limit:100`
- **THEN** at most 100 results are returned and the response limit is 100

#### Scenario: Truncation flag
- **WHEN** 250 items match and the effective limit is 100
- **THEN** 100 results are returned and `truncated` is true

### Requirement: Searches are cancellable
Every search phase that scans many records, including full scans, regular expressions and sorting, SHALL check for cancellation at least every 4,096 records and SHALL stop and return nothing once cancelled.

#### Scenario: Superseded keystroke
- **WHEN** a broad regular expression is running and a newer search from the same window replaces it
- **THEN** the older search stops and returns no results
