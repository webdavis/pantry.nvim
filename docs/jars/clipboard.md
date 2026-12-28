# clipboard

The clipboard jar copies things to the system clipboard by name: the line, the path of the file, a
GitHub link to the line, the diagnostic under the cursor, and more. Each copy says what it took and
how much. It never shows the text. Text taken from the buffer flashes for a moment, and text you
paste flashes in a color of its own. When there is nothing to copy, it warns and leaves the
clipboard as it was.

## Turn it on

Add `clipboard` to your setup. It needs Neovim 0.12 or newer.

```lua
require("pantry").setup({ clipboard = {} })
```

The clipboard jar maps no key. Pick the copies you want and give each one a key, as
[Map the copies](#map-the-copies) shows.

## What it needs

Every copy loads without these. A copy that needs one says so and copies nothing.

| To get                                            | What you need                                   |
| ------------------------------------------------- | ----------------------------------------------- |
| `relative_path` and `path_line` from the git root | git. Without it, they start from the cwd.       |
| `github_link`, `github_lines` and `commit`        | git, and a file inside a git repository.        |
| `symbol`                                          | A tree-sitter parser for the buffer's language. |
| The paste flash                                   | Neovim 0.13 or newer.                           |

## Copies

Each copy has a name. The mode is the one that `keys` maps it in.

| Name                   | Mode   | What it copies                                                          |
| ---------------------- | ------ | ----------------------------------------------------------------------- |
| `line_end`             | Normal | From the cursor to the last non-blank character of the line             |
| `line`                 | Normal | The line                                                                |
| `paragraph`            | Normal | The paragraph                                                           |
| `buffer`               | Normal | The whole buffer                                                        |
| `word`                 | Normal | The word under the cursor                                               |
| `WORD`                 | Normal | The WORD under the cursor                                               |
| `inside_parens`        | Normal | The text inside the nearest `( )` pair                                  |
| `inside_braces`        | Normal | The text inside the nearest `{ }` pair                                  |
| `inside_brackets`      | Normal | The text inside the nearest `[ ]` pair                                  |
| `inside_double_quotes` | Normal | The text inside the nearest pair of `"` quotes                          |
| `inside_single_quotes` | Normal | The text inside the nearest pair of `'` quotes                          |
| `filename`             | Normal | The file name, such as `init.lua`                                       |
| `relative_path`        | Normal | The path from the project root, such as `lua/pantry/init.lua`           |
| `absolute_path`        | Normal | The absolute path                                                       |
| `folder`               | Normal | The absolute path of the file's folder                                  |
| `path_line`            | Normal | The path and the line number, such as `lua/pantry/init.lua:12`          |
| `github_link`          | Normal | A GitHub link to the line                                               |
| `commit`               | Normal | The SHA of the commit that last changed the line                        |
| `symbol`               | Normal | The name of the function or class around the cursor                     |
| `diagnostic`           | Normal | The diagnostic messages on the line                                     |
| `diagnostics`          | Normal | Every diagnostic in the buffer, each with its line and column           |
| `command`              | Normal | The last `:` command                                                    |
| `search`               | Normal | The last search pattern                                                 |
| `message`              | Normal | The last message                                                        |
| `cwd`                  | Normal | The working directory                                                   |
| `url`                  | Normal | The URL under the cursor                                                |
| `selection`            | Visual | The selection, exactly as selected                                      |
| `selected_lines`       | Visual | The whole lines the selection sits in                                   |
| `dedented`             | Visual | The selection without the indent its lines share                        |
| `path_lines`           | Visual | The path and the selected lines, such as `lua/pantry/init.lua:12-18`    |
| `github_lines`         | Visual | A GitHub link to the selected lines                                     |
| `code_block`           | Visual | The selection as a fenced markdown code block, under its path and lines |

## Map the copies

The jar maps only the keys you give it. `keys` takes a key for each copy you want, and the jar maps
that key in the mode of its copy.

This [lazy.nvim](https://github.com/folke/lazy.nvim) spec gives every copy and the operator a key.
The keys are suggestions. Paste the spec, then change or remove any line:

```lua
{
  "webdavis/pantry.nvim",
  dependencies = { "nvim-treesitter/nvim-treesitter" },
  opts = {
    -- Add your other jars here, such as rsi = {}.
    clipboard = {
      keys = {
        Y = { "line_end", "selected_lines" },
        ["<leader>yl"] = "line",
        ["<leader>yp"] = "paragraph",
        ["<leader>ya"] = "buffer",
        ["<leader>yw"] = "word",
        ["<leader>yW"] = "WORD",
        ["<leader>y("] = "inside_parens",
        ["<leader>y)"] = "inside_parens",
        ["<leader>y{"] = "inside_braces",
        ["<leader>y}"] = "inside_braces",
        ["<leader>y["] = "inside_brackets",
        ["<leader>y]"] = "inside_brackets",
        ['<leader>y"'] = "inside_double_quotes",
        ["<leader>y'"] = "inside_single_quotes",
        ["<leader>yf"] = "filename",
        ["<leader>yr"] = "relative_path",
        ["<leader>yA"] = "absolute_path",
        ["<leader>yd"] = "folder",
        ["<leader>yL"] = "path_line",
        ["<leader>yg"] = "github_link",
        ["<leader>yc"] = "commit",
        ["<leader>ys"] = "symbol",
        ["<leader>yx"] = "diagnostic",
        ["<leader>yX"] = "diagnostics",
        ["<leader>y:"] = "command",
        ["<leader>y/"] = "search",
        ["<leader>ym"] = "message",
        ["<leader>y."] = "cwd",
        ["<leader>yu"] = "url",
        ["<leader>y"] = { "operator", "selection" },
        ["<leader>Yd"] = "dedented",
        ["<leader>YL"] = "path_lines",
        ["<leader>Yg"] = "github_lines",
        ["<leader>Y`"] = "code_block",
      },
    },
  },
}
```

A key can take a list of copies, one for each mode. `Y` above copies to the end of the line in
normal mode, and the whole selected lines in visual mode. `<leader>y` is the
[operator](#copy-a-motion) in normal mode, and copies the selection in visual mode. Two copies in
one mode stop setup with an error.

With another plugin manager, give `require("pantry").setup()` the same `clipboard` table.

If you already highlight every yank from a `TextYankPost` autocmd, add
`flash = { operator = false }` beside `keys`, so the operator's text flashes once and not twice.

### Keys that start with another key

When one key starts another, Neovim waits for the longer one. Two things follow in the example
above:

- In normal mode, `<leader>yl` wins over the operator `<leader>y` followed by the motion `l`. The
  operator still takes every motion that no longer key starts with, such as `<leader>yiw`.
- In visual mode, `<leader>y` is the only key that starts with `<leader>y`, so it copies at once.
  That is why the other visual copies start with `<leader>Y`. A visual key under `<leader>y` would
  make every plain `<leader>y` wait for `'timeoutlen'`.

## What every copy does

- The text goes to the `+` register, which is the system clipboard. `p` pastes it too.
- A message names the copy, such as `Copied relative path`. A copy of several lines also gives the
  number of lines, such as `Copied paragraph (9 lines)`. A copy from selected lines counts those
  lines, such as `Copied github lines (3 lines)`. The operator and a copy of your own give only the
  amount, such as `Copied 3 lines` or `Copied 12 characters`. The message never shows the
  copied text, so a secret does not go to `:messages`. Like each warning, it fits on one line, so it
  never asks you to press Enter.
- Text that sits in the buffer flashes for 200 milliseconds: a selection, a line, a word, a
  paragraph, the inside of a pair, a motion, the name that `symbol` took or the URL. A copy of
  anything else, such as a path, a link or a message, flashes nothing. The `flash` option turns this
  off or sets the time.
- When there is nothing to copy, a warning says why, such as
  `Nothing to copy: the buffer has no file`. The clipboard keeps what it had.
- When the clipboard command fails, a warning says `Not copied: the clipboard command failed`. The
  copy does not flash. A clipboard that copies in the background, such as `xclip`, reports its own
  failure later.
- When Neovim has no clipboard provider, as often over SSH or in a container, a warning says
  `Not copied: no clipboard provider`. The copy leaves every register as it was. `:h clipboard`
  lists the providers. `:checkhealth pantry` warns when there is none.
- A copy from visual mode leaves visual mode and keeps the cursor where it was.

## What a paste does

The text a paste adds flashes for 200 milliseconds in `PantryClipboardPaste`, a color apart from a
copy's. Only the added text flashes: the characters, the lines or the block. A second paste before
the flash ends moves the flash to the new text.

| Flashes                                                                      | Flashes nothing                                |
| ---------------------------------------------------------------------------- | ---------------------------------------------- |
| `p`, `P`, `gp`, `gP`, `]p` and `[p`, with a count, a register or a selection | `<C-r>` in insert mode and in the command line |
| `:put`, a dot repeat and a macro                                             | A paste into a terminal buffer                 |
| `<C-r><C-o>` in insert mode                                                  | A copy, by a key or by the operator            |
| A paste from your terminal, in normal or insert mode, and `nvim_put()`       | `".p`, the put of the last inserted text       |

A paste flashes in the buffer it went into, in every window on that buffer, even when it is not the
current one. The flash needs Neovim 0.13 or newer. On Neovim 0.12 a paste does not flash, and
`:checkhealth pantry` says so. `flash = { paste = false }` keeps the copy flash and turns the paste
flash off.

## Copy a motion

`operator` copies any motion or text object. Give it a key in `keys`, as the spec above does with
`<leader>y`. Its mode is normal. To map it yourself, map `operator()` with `expr = true`:

```lua
vim.keymap.set("n", "<leader>y", require("pantry.clipboard").operator, { expr = true })
```

Then `<leader>yiw` copies a word, `<leader>yip` a paragraph and `<leader>y$` the rest of the line.
The key runs Neovim's own `"+y`, so a count works and the dot command keeps what it had.

## Notes on some copies

- `line_end` takes a count: `3Y` copies to the end of the third line. Without a count it refuses a
  blank line.
- `paragraph` and the `inside_` copies read Neovim's own text objects, such as `ap` and `i(`. They
  leave the cursor and your registers alone. An empty pair such as `()` has nothing to copy.
- `selection` keeps the kind of the selection: charwise, linewise or blockwise. A block taken to the
  end of the line with `$` keeps each line whole.
- `relative_path`, `path_line` and `path_lines` start from the root of the file's git repository.
  Outside a git repository, they start from the working directory. A file outside that directory
  keeps its absolute path.
- `github_link` and `github_lines` use the SHA of the current commit. They need a GitHub `origin`
  remote and a file present in that commit. A staged new file has no link yet. When no remote
  branch has the commit, they still copy the link and warn `the commit is not pushed yet`. The link
  works after you push. When the buffer has unsaved changes, they warn
  `the buffer has unsaved changes`, because the lines on GitHub may differ.
- `commit` blames the buffer as it is now, so it finds the right line when you have not saved. A
  line that is not committed yet has no SHA.
- When the buffer's file is a symlink, git runs beside the target. GitHub links, `commit` and
  repository-relative paths use the target. `filename`, `absolute_path`, `folder` and paths
  relative to the working directory use the buffer's path.
- A terminal, a scratch buffer and every other buffer that is not a file has no file. The path
  copies and the git copies copy nothing there. A help buffer is a file.
- `symbol` gives the name of the nearest function, method or class around the cursor. A function
  without a name of its own gives the name it is assigned to, such as `M.run` in
  `M.run = function()`, and `run` in `local run = function()` and in the table field
  `run = function()`. In JavaScript and TypeScript, `const run = () => {}`, `run: function() {}`,
  `"run": function() {}` and the class field `run = () => {}` give `run`.
  `module.exports.run = function() {}` gives `module.exports.run`.
- `url` leaves out the punctuation that ends a sentence. It keeps a closing `)`, `]` or `}` only
  when the URL opens it, as in `https://en.wikipedia.org/wiki/Jar_(container)`.
- `diagnostics` writes one line for each diagnostic, such as `12:5: unused variable`.
- `message` gives the last line of `:messages`.
- `code_block` puts the path and the lines above the block, and the filetype after the fence. A
  buffer with no file gets the block alone.

## Colors

`PantryClipboardCopy` colors the flash of a copy. It links to `IncSearch`. `PantryClipboardPaste`
colors the flash of a paste. It links to `Cursor`, or to `DiffAdd` when `Cursor` sets neither a
background nor reverse in the colors in use: GUI colors with `termguicolors` and terminal colors
without. The link follows a new colorscheme and a change of `termguicolors`. A colorscheme can set
its own color for each.

A flash shows over the highlights of other plugins. One case is left to them: part of a line, on a
line that a plugin colors from edge to edge with its own text color, such as a rendered heading.

## Copies of your own

A copy of your own is a function. It gets a table about the cursor and returns the text to copy:

```lua
local clipboard = require("pantry.clipboard")

vim.keymap.set("n", "<leader>yt", function()
  clipboard.copy(function(ctx)
    return vim.bo[ctx.buf].filetype
  end)
end)
```

`keys` takes the same function in a table, with the mode and a description for the key:

```lua
require("pantry").setup({
  clipboard = {
    keys = {
      ["<leader>yt"] = {
        desc = "Copy the filetype",
        text = function(ctx)
          return vim.bo[ctx.buf].filetype
        end,
      },
    },
  },
})
```

The function gets these fields:

| Field        | Meaning                                                                                                                 |
| ------------ | ----------------------------------------------------------------------------------------------------------------------- |
| `buf`        | The buffer number.                                                                                                      |
| `path`       | The absolute path of the file, or `""` when the buffer has no file.                                                     |
| `real_path`  | `path` with every symlink followed. The same as `path` for a file that is not on disk.                                  |
| `cursor`     | The cursor as `{ line, column }`. The line starts at 1, the column at 0.                                                |
| `count`      | The count typed before the key, or 0.                                                                                   |
| `modified`   | `true` when the buffer has unsaved changes.                                                                             |
| `first_line` | The first selected line. In normal mode, the cursor line.                                                               |
| `last_line`  | The last selected line. In normal mode, the cursor line.                                                                |
| `selection`  | The selected text. Only in visual mode.                                                                                 |
| `regtype`    | `"v"`, `"V"` or `"b"` for the kind of selection. Only in visual mode.                                                   |
| `range`      | Where the selection sits, as a range. Only in visual mode.                                                              |
| `object`     | A function. `object("ip")` gives the text of that text object and its range, or `nil`.                                  |
| `git`        | A function. `git({ "rev-parse", "HEAD" })` runs git beside the file and gives what it printed, or `nil` when git fails. |

The function returns up to three values:

- The text to copy. A second value of `"v"`, `"V"` or `"b"` makes it paste as characters, lines or a
  block.
- `nil` or `""` when there is nothing to copy. A second value says why, and the warning shows it.
- A third value is the range in the buffer that the text came from, and that range flashes. Leave it
  out to flash nothing.
- A fourth value is a warning. The text still goes to the clipboard, and the message warns, such
  as `Copied github link: the commit is not pushed yet`.

A range is a table with `from`, `to` and `regtype`:

- `from` and `to` are the first and the last character, each as `{ line, column }`. The line starts
  at 1 and the column at 0, as in `cursor`.
- `regtype` is `"v"` for the characters from one to the other, or `"V"` for whole lines.

This copies the rest of the paragraph and flashes it:

```lua
require("pantry.clipboard").copy(function(ctx)
  local text, range = ctx.object("}")
  return text, nil, range
end)
```

## Options

The clipboard jar has two options.

| Option  | Default | Meaning                                                                        |
| ------- | ------- | ------------------------------------------------------------------------------ |
| `keys`  | `{}`    | Maps a key to a copy's name, a table with a copy of your own, or a list.       |
| `flash` | `true`  | `false` turns the flash off. A table sets how long it stays and who it is for. |

A table in `keys` has `text`, and can have `desc` and `mode`. `mode` is one mapping mode, such as
`"x"`, or a list of modes. It is `"n"` when you leave it out.

A name that no copy has stops setup with an error that says the key and the name. A bad option
stops setup too, before it maps anything, and the error names the option, like
`pantry.clipboard.keys[gy].text`.

Each setup starts again from the defaults. A key that an earlier setup mapped and this one leaves
out stops copying.

The `flash` table has three fields:

| Field      | Default | Meaning                                                      |
| ---------- | ------- | ------------------------------------------------------------ |
| `timeout`  | `200`   | How long a copy's or a paste's flash stays, in milliseconds. |
| `operator` | `true`  | `false` leaves the operator's copy without a flash.          |
| `paste`    | `true`  | `false` leaves a paste without a flash.                      |

The operator runs a real yank. Set `operator = false` when you already highlight every yank
yourself, so its text flashes once. Every other copy keeps its flash.

This keeps the flash for half a second:

```lua
require("pantry").setup({
  clipboard = {
    flash = { timeout = 500 },
  },
})
```

## Functions

| Function       | What it does                                                          |
| -------------- | --------------------------------------------------------------------- |
| `copy(what)`   | Runs the copy with that name, or the function you pass.               |
| `operator()`   | Starts a copy of the motion you type next. Map it with `expr = true`. |
| `disable()`    | Removes the keys setup mapped. Keys you mapped yourself stay.         |
| `is_enabled()` | Says whether the jar is set up and not disabled.                      |

Each function lives on the clipboard module. For example, copy the path and the line:

```lua
require("pantry.clipboard").copy("path_line")
```

`copy()` reads the mode it runs in. From a visual mapping, `copy("path_line")` gives the selected
lines, as `path_lines` does. From a normal mapping, `selection`, `dedented` and `code_block` have
no selection to read. They copy nothing and say that no text is selected.
