# sticky-context

The sticky-context jar shows where the cursor is. When the lines that open the blocks around the
cursor scroll off the top of the window, the jar shows them again in a header over the top rows.

For example, with the cursor deep in a loop, the header shows the function, then the loop, then the
`if` around the cursor:

```text
  7 M.run = function(items)
  6   for _, item in ipairs(items) do
  5     if item.ready then
    ▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼
```

Each pinned line has the colours of the file, on a greyer background than the window. A colour that
would be hard to read there is lifted to a contrast of at least 3 to 1. Its number says how many
lines it is above the cursor. A row of teeth ends the header.

## Turn it on

Add `sticky-context` to your setup. It needs Neovim 0.12 or newer and a tree-sitter parser for the
language of the file.

```lua
require("pantry").setup({ ["sticky-context"] = {} })
```

## What it pins

The jar reads the blocks around the cursor from the file's tree-sitter tree.

- Bash, C, C#, C++, Clojure, CMake, CSS, Dart, Diff, DTD, Elixir, fish, Git config, Go, GraphQL,
  Haskell, HCL, HEEx, HTML, HTTP, INI, Java, JavaScript, JSON, just, Kotlin, LaTeX, Lua, Make,
  Markdown, Ninja, Nix, Nushell, Perl, PHP, PowerShell, Protocol Buffers, Python, R, RON, Ruby,
  Rust, Scala, SCSS, SQL, Svelte, Swift, Terraform, TOML, Tree-sitter query, TSX, TypeScript,
  Typst, Vim script, Vue, XML, YAML, Zig and Zsh have their own lists of blocks.
- File and hunk pins need a `diff` command line in the patch, as in Git patches. A plain
  `diff -u` patch has no file or hunk pins.
- Other languages use the folds that their parser gives. A language with no folds uses every node
  that spans more than one line.
- A line that holds only brackets, such as `{` in JSON, is not pinned.

When there are more blocks than the header holds, the jar keeps the blocks nearest the cursor. It
always keeps the outermost function. If there is no function, it keeps the outermost section or
the top-level key. `+3` before the teeth says that three blocks are not shown.

The header never covers the cursor line. Near the top of the window it holds fewer lines. A closed
fold between a pinned line and the cursor counts as one line.

Each window has its own header. The teeth of a window that is not the current one are grey.

## With other things on the screen

The header counts the rows that the screen shows. Virtual lines, wrapped text, closed folds,
concealed lines and the empty rows of a diff all count. A block that you can still see below the
header is not pinned.

- **Pop-ups:** Every pop-up over a split shows above the header, such as a completion menu, a hover
  or a picker. The scrollbar of the search jar is under the header.
- **Floats that show code:** A float gets its own header once the cursor has been in it, such as a
  zoomed window. The header moves, hides and closes with its float.
- **Pop-ups over such a float:** The header is one level (`zindex`) above its float. A pop-up two
  or more levels above the float shows over the header. Neovim draws a pop-up at the level of the
  float under it while the cursor is in the float. When the cursor is in such a pop-up and it lies
  over the header, the header goes away until you leave the pop-up. A pop-up exactly one level
  above the float shows over the header only when it opened after the header.
- **Other floats:** A preview that the cursor has not been in gets no header. A float that shows no
  file, such as a scratch float, a terminal or a help page, gets none either.
- **Small windows:** The header leaves at least one row of the text. In a window under eight rows
  it has no row of facts, and it grows only after four lines that leave it more room.

The header shows the plain text of a line. Virtual text, inlay hints and concealing do not show in
it.

## Facts

The header also shows facts about the place the cursor is in. They sit on their own row under the
pinned lines, just above the teeth, on a band of their own colour:

```text
 31 main() {
 28   for host in alpha beta gamma; do
 27     if ! ping -c1 "$host" >/dev/null 2>&1; then
    main: callers run_checks · calls ping, send_to_pns ·  +4 −1 ·   · 39 lines
    ▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼
```

The row starts with the name of the function the facts are about. A dot separates the facts. Names
and counts are brighter than the words around them. The band starts and ends at the same columns as
the teeth. When there is no free row above the cursor, or there are no facts, there is no row.

Trouble does not go on the row: problems, warnings about the shape of the function and frequent
changes stay beside the function's line, in yellow or red.

The row shows the facts in this order, the most useful first, and as many as fit:

1. A failing test, in red.
2. The functions that call this one, by name: `callers run_checks, main`.
3. The project functions it calls: `calls ping, send_to_pns`.
4. Uncommitted changes: ` +4 −1`.
5. A passing test: ` `.
6. The size: `39 lines`.
7. Coverage, notes, references, implementations, relationships, breakpoints, search matches, the
   facts of JSON, YAML and Markdown, and the functions above and below.
8. The first line of the doc comment, only when it fits beside all the others.

When the row is too narrow, the longest list of names loses one name at a time and counts the rest:
`callers run_checks, load +1`, `calls ping +1`. When the lists are down to one name, whole facts drop,
the least useful first, and the lists get their names back. When the window widens, more facts
show. A window too narrow for even one fact shows no row.

The pinned line already shows what a function takes and returns, so the row leaves out Bash
arguments and the return type.

| Fact            | Example                    | When                                          |
| --------------- | -------------------------- | --------------------------------------------- |
| Problems        | `2 errors · 1 warning`     | The function has errors or warnings.          |
| Test result     | ` `, ` `, `  stale` | A report has a result for the test.      |
| Nesting         | `nesting 6`                | The branches nest 5 deep or deeper.           |
| Complexity      | `complexity 13`            | The function has more than 12 paths.          |
| Exit points     | `7 exit points`            | The function returns from more than 6 places. |
| Coverage        | `41% covered`              | A report measures the function, and not all lines ran. |
| Bash arguments  | `$1 label · $@ rest`       | A Bash function uses more positional arguments than its limit. |
| Uncommitted changes | ` +12 −3`             | The function has lines added to or removed from the last commit. |
| Last change     | `3d ago · Stephen`        | `history` is on and Git has a commit for the function. |
| Change frequency | `14 commits/90d`        | `history` is on, or the function changes often. |
| Notes           | `2 TODO · 1 FIXME`         | Its comments hold `TODO` or `FIXME`.          |
| Doc comment     | `Read the next record.`    | The function has a doc comment or docstring.  |
| Callers         | `callers run_checks, main` | The syntax tree confirms the server's call sites. |
| Callers by name | `callers run_checks`       | No server is attached. The search finds callers in this file or a name defined once in the project. |
| References      | `5 references`             | The server finds more references than callers. |
| Calls           | `calls parse, render`      | The function calls other functions defined in the project. |
| Implementations | `3 implementations`        | The server finds distinct implementing methods. |
| Family          | `implements Display`, `overrides Base.checkout` | The method implements or overrides a known declaration. |
| Size            | `18 lines`                 | Always, in a function.                        |
| Neighbours      | `after setup, before teardown` | A function is above or below it.          |
| Breakpoints     | `2 breakpoints`           | The function has breakpoint signs.           |
| Search matches  | `3 of 17 matches`         | Search highlighting is active and the buffer has matches. |
| List item       | `item 3 of 12`             | The cursor is in a list item of JSON or YAML. |
| Keys            | `7 keys`                   | The cursor is in an object of JSON or YAML.   |
| Path            | `.servers[2].tls`          | The cursor is at a key or list item in JSON or YAML. |
| Words and tasks | `212 words · 3 of 7 tasks` | The cursor is in a Markdown section.          |

The icons need a [Nerd Font](https://www.nerdfonts.com). With `icons = false` the row says
`git +12 −3` and `test ✓` instead.

Problems come from enabled Neovim diagnostic namespaces. When you turn diagnostics off, the count
updates at the next header refresh. Coverage and test results come from reports.
Syntax facts come from the file's tree-sitter tree. Markdown counts include subsections.

`3 of 17 matches` means that three of the buffer's 17 search matches are in the function.
The header skips the search fact if Neovim cannot finish counting within its time limit.
Breakpoint and search counts update on the next cursor move. `:nohlsearch` takes the search count
away at once.

Git facts do not show outside a repository or when Git is not installed.
The uncommitted count compares the current buffer, including unsaved edits, with `HEAD`. It counts
only lines in the function. It does not count staged changes separately. For a newly staged file,
all lines in the function count as additions. If the jar cannot separate a function edit from an
adjacent edit, the count does not show.

The last change and a calm change frequency show only with `history = true`. A frequent-change
warning always shows, with the 30-day count: `14 commits/90d · 5 in 30d`.

Coverage reads LCOV, Go cover profiles, LLVM coverage JSON and SimpleCov result sets.
The jar looks for reports above the source file. It reads pwe's `.pwe/lcov.info`, common paths such as
`coverage/lcov.info`, `cover.out`, `llvm-cov.json` and `coverage/.resultset.json`, and Swift's
`codecov` reports under `.build/debug` or `.build/release`.
Coverage needs a function that the jar can recognize.

Coverage appears after the cursor rests. The jar refreshes it when the report changes.
The jar keeps the last full report when a new report measures less than half as many files.
If only the smaller report measures the function, it says `the last test run reached 3 of 7 lines`.
Go profiles count statements instead of lines. If nothing ran, it says `the last test run did not reach it`.
If the jar still uses an older full report, it says `the last full test run did not reach it`.
If the function has changed since the report, or the tested source is not available, coverage is hidden.

The header groups calls by the function that contains them and names those functions, the ones in
this file first. A call from outside any function is named `top level`. In Bash it counts callers
in the current script and does not ask the language server for references.
Without a server, it can use `rg` in a Git project to look for callers by name.
Project calls include only definitions in files tracked by Git. Without a server that finds
definitions, calls name the functions of the same file. Caller searches also consider unsaved
edits in open project files.
The header asks for slow facts after the cursor rests and shows nothing while it waits.

### Test reports

The jar reads CTRF JSON and JUnit XML files in the project's `.pwe/` folder. pwe writes CTRF there.
For JUnit, configure your test runner to write its report to that folder.
The jar recognizes pytest, Bashunit, Busted, nextest, Swift Testing, XCTest, Vitest and Jest tests.
It matches the test's name and its file or suite, not its line number.
Include the source file path in the report if your runner can add it.
For `jest-junit`, set `outputDirectory: ".pwe"` and `addFileAttribute: "true"` in the reporter
options. The jar needs the file path to tell tests with the same title apart.
Fileless nextest results need Cargo to identify the test binary.

The header shows a passing ` ` or a failing ` ` after the cursor rests. It refreshes when a
report changes. Skipped tests and tests without a result show nothing.
A failure turns yellow and says `  stale` if you have unsaved edits or the source file is newer
than the result. When the test is not the function the row is about, the result sits beside the
test's own pinned line.

## Keys

The keys work in normal mode.

| Key           | Action                                                |
| ------------- | ----------------------------------------------------- |
| `<M-->`       | Show fewer lines in the header. At 0 the header goes. |
| `<M-=>`       | Show more lines in the header.                        |
| `<M-_>`       | Show the previous view.                               |
| `<M-+>`       | Show the next view.                                   |
| `<M-0>`       | Peek: show every block until the cursor moves.        |
| `<leader>ys`  | Copy the path to the cursor.                          |
| `<LeftMouse>` | A click on a pinned line goes to that line.           |

A click anywhere else does what it does without the jar. The jar does not replace a key that you
mapped yourself before setup.

### Views

There are two views:

- Everything: every block.
- Definitions: classes, functions, keys and sections only.

### Peek

Peek shows every block around the cursor in every view, up to the height of the window. The header
goes back to its usual height when the cursor moves.

### Copy the path

`<leader>ys` copies the path to the cursor to the `+` register:

- In code, the names of the blocks: `Parser > run > for`.
- In JSON and YAML, a `jq` path: `.servers[2].tls`. A key that is not a plain name is quoted:
  `."a.b"`.
- In Markdown, LaTeX and Typst, the section titles: `Install > With lazy.nvim`.

## Focus

When the focus jar is on, the number of the pinned line that opens the lit block has its own colour.
The colour moves when focus shows more or less.

## Colors

| Group                              | Colors                                    | Links to          |
| ---------------------------------- | ----------------------------------------- | ----------------- |
| `PantryStickyContext`              | The header                                | Made from `Normal` |
| `PantryStickyContextFacts`         | The band of the fact row                  | Made from the header |
| `PantryStickyContextNumber`        | The numbers                               | `CursorLineNr`    |
| `PantryStickyContextLit`           | The number of focus's lit block           | `DiagnosticWarn`  |
| `PantryStickyContextFactName`      | The function's name on the fact row       | Bold text         |
| `PantryStickyContextFactWord`      | The words and dots of the fact row        | Made from the text |
| `PantryStickyContextFactCallers`   | The names of the callers                  | `Function`        |
| `PantryStickyContextFactCalls`     | The names of the calls                    | `Character`       |
| `PantryStickyContextFactGit`       | The git icon                              | `Constant`        |
| `PantryStickyContextFactAdded`     | Added lines                               | `Added`           |
| `PantryStickyContextFactRemoved`   | Removed lines                             | `Removed`         |
| `PantryStickyContextFactPassed`    | A passing test                            | `DiagnosticOk`    |
| `PantryStickyContextFactFailed`    | A failing test                            | Bold `DiagnosticError` |
| `PantryStickyContextFactWarn`      | A fact past its limit or a stale test failure | `DiagnosticWarn`  |
| `PantryStickyContextFactError`     | Errors                                    | `DiagnosticError` |
| `PantryStickyContextTeethStart`    | The first tooth                           | `Function`        |
| `PantryStickyContextTeethMiddle`   | The middle tooth                          | `Keyword`         |
| `PantryStickyContextTeethEnd`      | The last tooth                            | `Constant`        |
| `PantryStickyContextTeethInactive` | The teeth of a window that is not current | `NonText`         |

The header's background is `Normal`'s background with most of its colour taken out: darker on a
dark colorscheme, a little darker on a light one. The fact band is one step lighter on a dark
colorscheme and one step darker on a light one. Both follow a change of colorscheme or of
`background`. When `Normal` has no background, the header links to `NormalFloat` and the band to
`CursorLine`.

The teeth between the first, middle and last tooth blend from one colour to the next. A colorscheme
can set its own colour for each group. The jar keeps a colour that you set.

## Options

| Option     | Default   | Meaning                                                            |
| ---------- | --------- | ------------------------------------------------------------------ |
| `height`   | `4`       | The most lines the header shows. `0` hides it.                     |
| `heights`  | `{}`      | A height per filetype, such as `{ json = 6 }`.                     |
| `limits`   | see below | When facts show or turn yellow.                                    |
| `remember` | `false`   | Set to `true` to keep the height of each file after Neovim closes. |
| `history`  | `false`   | Set to `true` to show when the function last changed and how often. |
| `icons`    | `true`    | Set to `false` to use words instead of Nerd Font icons.            |
| `keys`     | see above | Set a key to another key, or to `false` to leave it unmapped.      |
| `enabled`  | `true`    | Set to `false` to leave the jar out.                               |

The names in `keys` are `fewer`, `more`, `previous_view`, `next_view`, `peek`, `copy_path` and
`click`.

`limits` holds `nesting = 5`, `complexity = 12`, `exits = 6`, `arguments = 5`, `commits = 5` and
`coverage = 80`.
Nesting shows at its limit or deeper. Complexity and exit points show past their limit.
Bash arguments turn yellow past their limit. Change frequency turns yellow when the function has at
least `commits` changes in the past 30 days.
Coverage turns yellow below `limits.coverage`. Use a whole percentage from 0 to 100.
The jar uses `PantryStickyContextFactWarn` for yellow coverage.

With `remember = true`, the jar writes the heights to `sticky-context.json` in the `pantry` folder
of Neovim's state folder (`:echo stdpath("state")`).

Each setup starts from these defaults. An option you leave out of a later setup goes back to its
default.

This shows six lines in JSON and YAML, and copies the path with `<leader>cp`:

```lua
require("pantry").setup({
  ["sticky-context"] = {
    heights = { json = 6, yaml = 6 },
    keys = { copy_path = "<leader>cp" },
  },
})
```

## Functions

| Function       | What it does                     |
| -------------- | -------------------------------- |
| `enable()`     | Shows the headers.               |
| `disable()`    | Takes the headers and keys away. |
| `is_enabled()` | Says whether the jar is on.      |
