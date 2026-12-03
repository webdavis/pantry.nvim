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

Each pinned line has the same colours as in the file. Its number says how many lines it is above the
cursor. A row of teeth ends the header.

## Turn it on

Add `sticky-context` to your setup. It needs Neovim 0.12 or newer and a tree-sitter parser for the
language of the file.

```lua
require("pantry").setup({ ["sticky-context"] = {} })
```

## What it pins

The jar reads the blocks around the cursor from the file's tree-sitter tree.

- Lua, JSON, YAML, TOML, Markdown, Python, Rust, Swift and Bash have their own list of blocks.
- Other languages use the folds that their parser gives. A language with no folds uses every node
  that spans more than one line.
- A line that holds only brackets, such as `{` in JSON, is not pinned.

When there are more blocks than the header holds, the jar keeps the blocks nearest the cursor. It
always keeps the outermost function. In a file with no functions, such as JSON, it keeps the
top-level key. `+3` before the teeth says that three blocks are not shown.

The header never covers the cursor line. Near the top of the window it holds fewer lines. A closed
fold between a pinned line and the cursor counts as one line.

Each window has its own header. The teeth of a window that is not the current one are grey.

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
- Definitions: classes, functions, keys and Markdown sections only.

### Peek

Peek shows every block around the cursor in every view, up to the height of the window. The header
goes back to its usual height when the cursor moves.

### Copy the path

`<leader>ys` copies the path to the cursor to the `+` register:

- In code, the names of the blocks: `Parser > run > for`.
- In JSON and YAML, a `jq` path: `.servers[2].tls`. A key that is not a plain name is quoted:
  `."a.b"`.
- In Markdown, the headings: `Install > With lazy.nvim`.

## Focus

When the focus jar is on, the number of the pinned line that opens the lit block has its own colour.
The colour moves when focus shows more or less.

## Colors

| Group                              | Colors                                    | Links to         |
| ---------------------------------- | ----------------------------------------- | ---------------- |
| `PantryStickyContext`              | The header                                | `NormalFloat`    |
| `PantryStickyContextNumber`        | The numbers                               | `CursorLineNr`   |
| `PantryStickyContextLit`           | The number of focus's lit block           | `DiagnosticWarn` |
| `PantryStickyContextTeethStart`    | The first tooth                           | `Function`       |
| `PantryStickyContextTeethMiddle`   | The middle tooth                          | `Keyword`        |
| `PantryStickyContextTeethEnd`      | The last tooth                            | `Constant`       |
| `PantryStickyContextTeethInactive` | The teeth of a window that is not current | `NonText`        |

The teeth between the first, middle and last tooth blend from one colour to the next. A colorscheme
can set its own colour for each group. The jar keeps a colour that you set.

## Options

| Option     | Default   | Meaning                                                            |
| ---------- | --------- | ------------------------------------------------------------------ |
| `height`   | `4`       | The most lines the header shows. `0` hides it.                     |
| `heights`  | `{}`      | A height per filetype, such as `{ json = 6 }`.                     |
| `remember` | `false`   | Set to `true` to keep the height of each file after Neovim closes. |
| `keys`     | see above | Set a key to another key, or to `false` to leave it unmapped.      |
| `enabled`  | `true`    | Set to `false` to leave the jar out.                               |

The names in `keys` are `fewer`, `more`, `previous_view`, `next_view`, `peek`, `copy_path` and
`click`.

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
