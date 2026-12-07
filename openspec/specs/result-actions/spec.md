# result-actions Specification

## Purpose

Defines what the person can do with a result: open, open with, reveal, copy, move to the Trash with an identity check, and export results. It also states that no other file changes happen.

## Requirements

### Requirement: Open and reveal
Double-clicking a row, File > Open (⌘O) or the shortcut menu's **Open** SHALL open the item with its default application. **Reveal in Finder** (⇧⌘R) SHALL select the item in a Finder window. These actions SHALL use the macOS workspace and SHALL be disabled when no row is selected.

#### Scenario: Double-click
- **WHEN** the person double-clicks a PDF result
- **THEN** it opens in the default PDF application

### Requirement: Open With
The shortcut menu's **Open With** submenu SHALL list every application macOS reports for the item, mark the default one with ` (default)`, and end with **Choose Application…**, which opens a picker in `/Applications` limited to applications. If the application with bundle ID `io.alesloas.notepad-studio` is installed and not already listed, it SHALL be added to the list.

#### Scenario: Choose another app
- **WHEN** the person picks **Choose Application…** and selects TextEdit
- **THEN** the item opens in TextEdit

### Requirement: Copy name and path
**Copy Path** (⇧⌘C) SHALL put the item's full path on the clipboard as plain text, and **Copy Name** SHALL put its name, replacing the clipboard's contents.

#### Scenario: Copy path
- **WHEN** the person chooses **Copy Path** on `/Users/me/a.txt`
- **THEN** the clipboard holds `/Users/me/a.txt`

### Requirement: Move to Trash asks for confirmation
**Move to Trash** SHALL ask `Move “NAME” to the Trash?`, showing the path, with a destructive **Move to Trash** button and **Cancel**. A failed move SHALL show `Couldn’t move “NAME” to the Trash` with the system error.

#### Scenario: Cancelled
- **WHEN** the person clicks **Cancel**
- **THEN** nothing is moved

### Requirement: Move to Trash checks the item's identity
The app SHALL record the item's device and inode when its row is selected, or when the shortcut menu opens. After confirmation it SHALL check the path again. If the path is gone or now has a different device or inode, it SHALL move nothing and show `The item changed before it could be moved` with `Nothing was moved. Select the item again and retry.` If no identity was recorded for that path, it SHALL show a file-not-found error and move nothing.

#### Scenario: Confirmed
- **WHEN** the person confirms the move and the item is unchanged
- **THEN** the item is moved to the Trash

#### Scenario: Replaced before confirmation
- **WHEN** the file is replaced by another file at the same path while the dialog is open
- **THEN** after confirmation nothing is moved and the "item changed" alert is shown

### Requirement: Export results
File > Export Results… (⇧⌘E) SHALL save the rows currently shown to a file the person chooses, defaulting to `EverythingMac-results.tsv`. It SHALL be disabled when there are no rows.

#### Scenario: Export
- **WHEN** 3 rows are shown and the person exports them
- **THEN** the file has a header line and 3 data lines

### Requirement: Export format
The export SHALL be UTF-8 with the header `Name`, `Path`, `Size`, `Kind`, `Date Modified` and one tab-separated line per row. Size SHALL be the byte count, or empty for folders. Date Modified SHALL use `yyyy-MM-dd HH:mm:ss` in the Mac's time zone. Values SHALL be written as they are, without quoting or escaping.

#### Scenario: Folder row
- **WHEN** an exported row is a folder
- **THEN** its Size field is empty and its Kind is `Folder`

### Requirement: No other file changes
The app SHALL NOT change, rename or delete files except through a confirmed Move to Trash. URL and Shortcuts requests SHALL NOT trigger any file action.

#### Scenario: URL request
- **WHEN** an `everythingmac://search` URL is opened
- **THEN** it only runs a search
