# query-language Specification

## Purpose

Defines the search query syntax: plain terms, quoting, filters, Boolean operators, the older slash commands, value formats and validation messages. The app, Shortcuts, URLs and the command-line tool all pass query text to this one parser.

## Requirements

### Requirement: Two query syntaxes share one plan
The parser SHALL choose the structured syntax when the query contains, outside quotes, any of the uppercase words `AND`, `OR`, `XOR` or `NOT`, a `(` or `)`, or a word of the form `name:value` whose `name` is one or more letters or hyphens. Otherwise it SHALL use the compact syntax, in which whitespace-separated terms are ANDed and words starting with `/` are commands. Both syntaxes SHALL produce one query plan that the search engine runs.

#### Scenario: Plain words use the compact syntax
- **WHEN** the query is `annual report`
- **THEN** the compact syntax is used and both terms must match

#### Scenario: A filter switches to the structured syntax
- **WHEN** the query is `report filetype:pdf`
- **THEN** the structured syntax is used

#### Scenario: A colon after digits does not switch syntax
- **WHEN** the query is `12:30`
- **THEN** the compact syntax is used and `12:30` is a plain term

### Requirement: Plain terms and quoting
A word that is not an operator or a filter SHALL be a text term. Double quotes SHALL group characters, including spaces and parentheses, into one term, and the quote characters SHALL be removed. A quoted `AND`, `OR`, `XOR` or `NOT` SHALL be a text term, not an operator. Operators SHALL be recognised only in uppercase.

#### Scenario: Quoted phrase
- **WHEN** the query is `"annual report" filetype:pdf`
- **THEN** `annual report` is one term, including the space

#### Scenario: Lowercase operator word
- **WHEN** the query is `cats and dogs`
- **THEN** `and` is a text term and all three terms must match

#### Scenario: Unbalanced quotes
- **WHEN** a structured query contains an odd number of `"` characters
- **THEN** the query is invalid with the message `Missing closing quote.`

### Requirement: Boolean operators and precedence
The structured syntax SHALL support `NOT`, `AND`, `XOR` and `OR`, from tightest to loosest binding, and parentheses for grouping. Adjacent expressions with no operator between them SHALL be ANDed. `XOR` SHALL match an item that matches exactly one side.

#### Scenario: OR of grouped expressions
- **WHEN** the query is `(marvel in:~/Desktop) OR (codex in:~/Downloads type:folder)`
- **THEN** an item matches if it satisfies either parenthesised group

#### Scenario: NOT excludes
- **WHEN** the query is `package in:~/Source NOT path:node_modules`
- **THEN** items under `~/Source` whose name contains `package` match unless their full path contains `node_modules`

#### Scenario: Implicit AND binds tighter than OR
- **WHEN** the query is `a b OR c`
- **THEN** it means `(a AND b) OR c`

### Requirement: Structured filters
The structured syntax SHALL accept these filter names, case-insensitively: `name`, `path`, `in`, `filetype`, `ext`, `regex`, `rx`, `type`, `size`, `modified` and `limit`. Each SHALL take the text after its first colon as its value. A value SHALL NOT be empty. An unknown filter name SHALL make the query invalid.

#### Scenario: Unknown filter
- **WHEN** the query is `re:thing`
- **THEN** the query is invalid with the message `Unknown filter re:. Type part of a filter name to see suggestions.`

#### Scenario: Empty value
- **WHEN** the query is `size:`
- **THEN** the query is invalid with the message `size: needs a value.`

### Requirement: Text and folder filter values
`name:` SHALL match its text against the item name, the same as a plain term. `path:` SHALL match its text against the full path. `in:` SHALL take an absolute path or one starting with `~`; `~` SHALL expand to the home folder and one trailing `/` SHALL be dropped. `regex:` and `rx:` SHALL take a regular expression that must compile.

#### Scenario: Relative folder rejected
- **WHEN** the query is `in:Documents`
- **THEN** the query is invalid with the message `in: expects an absolute path or one beginning with ~.`

#### Scenario: Home folder
- **WHEN** the query is `in:~/Downloads/`
- **THEN** the folder filter is the home folder's `Downloads` path with no trailing slash

### Requirement: File type and kind values
`filetype:` and `ext:` SHALL take comma-separated extensions. Leading and trailing dots SHALL be removed, and no value may be empty. `type:` SHALL take `file`, `files`, `folder`, `folders`, `directory` or `directories`, ignoring case.

#### Scenario: Extensions with dots
- **WHEN** the query is `filetype:.md,docx`
- **THEN** items with extension `md` or `docx` match

#### Scenario: Trailing comma
- **WHEN** the query is `filetype:md,`
- **THEN** the query is invalid with the message `filetype: expects comma-separated extensions, such as md,docx.`

### Requirement: Size values
`size:` SHALL take a byte count with an optional unit `b`, `kb`, `mb`, `gb` or `tb`, in powers of 1,024. The count SHALL be exact when bare, or follow one of `<`, `<=`, `=`, `>=` or `>`, or form an inclusive range `LOW..HIGH` where LOW is no greater than HIGH. Fractional counts SHALL be allowed.

#### Scenario: Size range
- **WHEN** the query is `size:1mb..10mb`
- **THEN** items from 1,048,576 to 10,485,760 bytes inclusive match

#### Scenario: Reversed range
- **WHEN** the query is `size:10mb..1mb`
- **THEN** the query is invalid

### Requirement: Date values
`modified:` SHALL take `today`, `Nd` for the last N days from now (N at least 0), a date `yyyy-MM-dd`, or an inclusive date range `DATE..DATE`. Dates SHALL use the Mac's current time zone and cover whole days.

#### Scenario: Relative date
- **WHEN** the query is `modified:7d`
- **THEN** items modified at or after the moment 7 days before now match

#### Scenario: Date range covers whole days
- **WHEN** the query is `modified:2026-01-01..2026-01-31`
- **THEN** items modified from the start of 1 January to the last second of 31 January match

### Requirement: Limit values
`limit:` SHALL take a positive integer and cap it at 10,000.

#### Scenario: Limit above maximum
- **WHEN** the query is `report limit:50000`
- **THEN** the plan's limit is 10,000

#### Scenario: Zero
- **WHEN** the query is `limit:0`
- **THEN** the query is invalid with the message `limit: expects a positive number.`

### Requirement: Invalid queries match nothing
An invalid query SHALL match nothing and SHALL carry the first error found as its message.

#### Scenario: Two errors
- **WHEN** the query is `size:big type:thing`
- **THEN** the message is `size: expects bytes such as >100mb or 1mb..1gb.`

### Requirement: Structure error messages
The structured syntax SHALL report `OR needs an expression on both sides.` for a dangling operator (and the same wording for `AND` and `XOR`), `NOT needs an expression after it.`, `Parentheses cannot be empty.`, `Missing closing parenthesis.`, and `Unexpected token X.` for a leftover token X.

#### Scenario: Empty parentheses
- **WHEN** the query is `()`
- **THEN** the query is invalid with the message `Parentheses cannot be empty.`

#### Scenario: Dangling operator
- **WHEN** the query is `report OR`
- **THEN** the query is invalid with the message `OR needs an expression on both sides.` and returns no results

#### Scenario: Stray closing parenthesis
- **WHEN** the query is `a )`
- **THEN** the query is invalid with the message `Unexpected token ).`

### Requirement: Value error messages
The structured syntax SHALL report `filetype: expects comma-separated extensions, such as md,docx.`, `Invalid regular expression: ` followed by the system's description, `type: expects file or folder.`, `size: expects bytes such as >100mb or 1mb..1gb.`, `modified: expects today, Nd, DATE, or DATE..DATE.` and `limit: expects a positive number.`

#### Scenario: Bad kind
- **WHEN** the query is `type:link`
- **THEN** the query is invalid with the message `type: expects file or folder.`

### Requirement: The limit filter applies to the whole query
A `limit:` filter SHALL set the result limit for the whole query wherever it appears, including inside an `OR` branch or parentheses. It SHALL NOT itself restrict which items match. A query that contains only `limit:` SHALL match every item.

#### Scenario: Limit inside a branch
- **WHEN** the query is `a OR (b limit:5)`
- **THEN** at most 5 results are returned and items matching `a` still qualify

### Requirement: An empty query matches everything
An empty or whitespace-only query SHALL be valid and SHALL match every live item in the index.

#### Scenario: Blank search field
- **WHEN** the search text is empty
- **THEN** every indexed item is a match, subject to the result limit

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

### Requirement: Slash words that are not commands are path terms
In the compact syntax, a word starting with `/` that is not one of the slash commands SHALL be a path term. An item SHALL match only if its full path contains the path term, whatever the Match Path setting. Like `/not`, a path term SHALL apply to the whole query, including every `/or` alternative.

#### Scenario: Pasted path with Match Path off
- **WHEN** the query is `/Users` and Match Path is off
- **THEN** the query is valid and items whose full path contains `/Users` match

#### Scenario: Path term with other terms
- **WHEN** the query is `report /Users/me /or invoice`
- **THEN** items whose full path contains `/Users/me` and whose name contains `report` or `invoice` match
