# search-entry-points Specification

## Purpose

Defines the ways to start a search from outside the window: the `everythingmac://search` URL scheme, the Shortcuts action, the global search shortcut and the menu bar entry.

## Requirements

### Requirement: Search URL scheme
The app SHALL handle URLs of the form `everythingmac://search?q=<percent-encoded query>`, matching the scheme and host without regard to case. The URL SHALL have no user, password, port or fragment, an empty path or `/`, and exactly one query parameter named `q`. Every `%` in the value SHALL be followed by two hexadecimal digits.

#### Scenario: Valid URL
- **WHEN** `everythingmac://search?q=filetype%3Apdf%20annual%20report` is opened
- **THEN** the search window shows `filetype:pdf annual report` and its results

### Requirement: Invalid URLs
Any other `everythingmac:` URL SHALL show `This is not a valid EverythingMac search URL.` in a dismissible banner and bring the search window forward without changing the current search.

#### Scenario: Extra parameter
- **WHEN** `everythingmac://search?q=report&limit=5` is opened
- **THEN** the banner shows `This is not a valid EverythingMac search URL.`

#### Scenario: Bad percent encoding
- **WHEN** `everythingmac://search?q=100%` is opened
- **THEN** the banner shows `This is not a valid EverythingMac search URL.`

### Requirement: Presented query validation
A query from a URL or Shortcuts SHALL be rejected when it is blank (`A search query cannot be blank.`), contains NUL (`A search query cannot contain a NUL character.`) or is longer than 16 KiB of UTF-8 (`A search query must be at most 16 KiB.`).

#### Scenario: Blank URL query
- **WHEN** `everythingmac://search?q=%20` is opened
- **THEN** the banner shows `A search query cannot be blank.`

### Requirement: Presented queries use fixed defaults
A query from a URL or Shortcuts SHALL replace the search text, clear the selection, and run with sort by name ascending, Match Path, Match Case and Match Whole Word off, and a 5,000-row limit. It SHALL NOT change the saved preferences. The search field SHALL take focus with the query selected.

#### Scenario: Saved options ignored
- **WHEN** Match Case is saved as on and a Shortcuts request runs `report`
- **THEN** the search runs with Match Case off and the saved preference stays on

### Requirement: Search window routing
A URL, Shortcuts or global-shortcut request SHALL reuse the frontmost search window, unminimising it if needed, or open one if none exists. It SHALL activate and unhide the app. A request that arrives before the app's scene is ready SHALL be kept and delivered once a window exists. Only the latest waiting request SHALL be kept.

#### Scenario: No window open
- **WHEN** every window is closed and a search URL is opened
- **THEN** a search window opens and runs the query

### Requirement: Shortcuts action
The app SHALL provide an App Intent titled `Search EverythingMac` with one `Query` text parameter, which prompts `What do you want to search for?` when missing. Running it SHALL open the app and present the query. It SHALL also be offered as the App Shortcut phrase `Search in EverythingMac`.

#### Scenario: Ask Each Time
- **WHEN** a shortcut runs the action with **Ask Each Time** and the person enters `filetype:pdf`
- **THEN** EverythingMac opens with `filetype:pdf` in the search field

### Requirement: Global search shortcut
Settings > General SHALL offer **Global search shortcut**, off by default, with a recorder, **Clear** and **Restore Suggested**. The suggested shortcut SHALL be Control-Option-Space. The app SHALL register the shortcut with the Carbon hot-key API only while the app runs, without asking for Accessibility or Input Monitoring permission. Pressing it SHALL show the search window and focus the field.

#### Scenario: Clear
- **WHEN** the person clicks **Clear**
- **THEN** the shortcut is turned off and reset to Control-Option-Space

### Requirement: Shortcut validation
A recorded shortcut SHALL include Command or Control and a key that is not a modifier. It SHALL NOT be Command-Space or Command-Tab. An invalid recording SHALL leave the shortcut unchanged and show the reason.

#### Scenario: Reserved combination
- **WHEN** the person records Command-Space
- **THEN** Settings shows `Command-Space is reserved by macOS. Choose another shortcut.` and the shortcut is unchanged

#### Scenario: No Command or Control
- **WHEN** the person records Option-K
- **THEN** Settings shows `Add Command or Control to the shortcut.`

### Requirement: Shortcut registration failures
If registering a new shortcut fails, the previous shortcut SHALL stay active and Settings SHALL show `That shortcut is already in use by another application.` or `macOS could not register this shortcut (error N).` If the saved shortcut cannot be registered at launch, the shortcut SHALL be turned off. The state SHALL be saved under `pref.globalShortcut.enabled`, `pref.globalShortcut.keyCode` and `pref.globalShortcut.modifiers`.

#### Scenario: Conflict
- **WHEN** another app already holds the recorded combination
- **THEN** the old shortcut keeps working and Settings shows `That shortcut is already in use by another application.`

### Requirement: Menu bar entry
Settings > General SHALL offer **Show in menu bar**, off by default and saved as `pref.showInMenuBar`. The menu SHALL contain **Search EverythingMac**, **Settings…** and **Quit EverythingMac**. The menu bar entry and global shortcut SHALL stay available with all windows closed and SHALL go away when the app quits; the background services SHALL keep running.

#### Scenario: Quit from the menu bar
- **WHEN** the person chooses **Quit EverythingMac** from the menu bar entry
- **THEN** the app quits and command-line searches still work
