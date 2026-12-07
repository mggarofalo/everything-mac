## MODIFIED Requirements

### Requirement: Compact slash commands
The compact syntax SHALL accept these commands, ignoring case: `/filetype`, `/in`, `/limit`, `/modified`, `/not`, `/or`, `/regex`, `/size` and `/type`. Each command except `/or` and `/regex` SHALL take the next word as its value, with the same rules as the matching filter. `/not X` SHALL exclude items whose full path matches X. `/or` SHALL start an alternative group. `/regex` SHALL take the rest of the query as its pattern. Any other word starting with `/` SHALL NOT be a command.

#### Scenario: Composed commands
- **WHEN** the query is `/filetype md /not Archive`
- **THEN** Markdown files whose full path does not contain `Archive` match

#### Scenario: Alternatives
- **WHEN** the query is `/filetype md /or report`
- **THEN** items that are Markdown files or whose name contains `report` match

#### Scenario: Slash word that is not a command
- **WHEN** the query is `/Users`
- **THEN** the query is valid and `/Users` is a path term, not a command

#### Scenario: Missing argument
- **WHEN** the query is `/filetype`
- **THEN** the query is invalid with the message `/filetype needs one argument.`

#### Scenario: Regex as an alternative
- **WHEN** the query is `a /or /regex b`
- **THEN** the query is invalid with the message `/regex cannot be used as an /or alternative.`

## ADDED Requirements

### Requirement: Slash words that are not commands are path terms
In the compact syntax, a word starting with `/` that is not one of the slash commands SHALL be a path term. An item SHALL match only if its full path contains the path term, whatever the Match Path setting. Like `/not`, a path term SHALL apply to the whole query, including every `/or` alternative.

#### Scenario: Pasted path with Match Path off
- **WHEN** the query is `/Users` and Match Path is off
- **THEN** the query is valid and items whose full path contains `/Users` match

#### Scenario: Path term with other terms
- **WHEN** the query is `report /Users/me /or invoice`
- **THEN** items whose full path contains `/Users/me` and whose name contains `report` or `invoice` match
