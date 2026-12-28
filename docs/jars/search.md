# search

The search jar shows where you are in a search. It adds counts, key hints, a scrollbar that marks
the matches and a list of matches to Neovim's own `/`, `?`, `*`, `#`, `n` and `N`.

The jar takes none of those keys. It draws only while search highlighting is on, so `:nohlsearch`
clears everything it shows.

## Turn it on

Add `search` to your setup. It needs Neovim 0.12 or newer, and `'hlsearch'` on, as it is by default.

```lua
require("pantry").setup({ search = {} })
```

The jar shows the count at the end of the line, so it hides Neovim's own `[1/10]` by adding `S` to
`'shortmess'`. Set `native_count = true` to keep Neovim's count.

## What it draws

After a search, every window that shows the buffer gets these pieces, each counted from that
window's own cursor. A floating window gets them only when it shows a file and the cursor has been in
it, such as a zoomed window. A preview stays as it is until you enter it. A terminal gets them only
while you read it in Normal mode, so they never lie over a program that you use.

- **Position**, on by default. The line of the current match ends with `4/12`: the match is the
  4th of 12. When the cursor is off a match, the current match is the last one before the cursor,
  as in Neovim's own count. Before the first match the count shows `0` and no line has the
  position. The position shows only when the line leaves room for all of it.
- **Badge**, off by default. The count, such as `4/12`, sits at the top right corner of the window.
  It lies over the end of the top line and moves no text. It stays away when the top line ends
  with the position.
- **Hints**, off by default. A line with a match ends with the keys that take you to its first
  match, such as `↓ 3n` or `↑ 2N`. The arrow says where the match is. The key follows the direction
  of the search, so after `?` it is `n` that goes up. A hint shows only when the line leaves room for
  all of it.
- **Numbers**, off by default. Each match on screen shows its number right after it, such as
  `fee‹7›()`. The number moves the text after it to the right, so it hides nothing.
  [`go()`](#go-to-a-match-by-its-number) takes you to a number.
- **Folds**, on by default. A closed fold that hides matches shows the count at its right edge, such
  as `3 matches`.
- **Scrollbar**, off by default. A scrollbar one column wide runs down the right edge of the window.
  Its faint track is the whole file squeezed to the height of the window. The thumb covers the rows
  that stand for the lines on screen. A row whose lines hold a match has a tick, and the tick of the
  current match is brighter. A file shorter than the window gets one row for each line.

The jar draws the position, the badge, the hints, the numbers and the fold counts only on the lines
on screen. It scans again when the pattern, buffer text or case settings change. In insert mode it
keeps the last count, and it counts again when you leave insert mode. Once you type or remove a line
there, only the badge and the scrollbar stay until then. When the cursor moves or the
window scrolls, the jar redraws only the rows whose labels change.

In a large buffer the jar stops counting after about 20 milliseconds, from the top of the buffer
down. The total then shows as at least that many, such as `3/>2400`. Neovim's own count does the
same, such as `[>99/>99]`. When the cursor is past the lines it read, the cursor line ends with
`>2400/>2400`. The count also leaves out a line over 100 000 bytes and shows its total as `>N`.
The jar labels only the matches it has found. `next()`, `prev()`, `go()`, `list()` and
`quickfix()` always count every match.

The jar checks one line at a time. If a pattern can span lines, such as `foo\nbar`, the badge and
`status()` show `spans lines, not counted`. The jar hides the labels and scrollbar. `list()` and
`quickfix()` say `the pattern spans lines, no list`. Use Neovim's `n` and `N` to jump to the
matches.

The scrollbar is a small floating window, not text in the buffer. The thumb follows the lines on
screen, so it stays right when lines wrap and when folds are closed. The scrollbar covers the last
column of the window instead of moving your text. A window shows it only when its text is at least
`min_width` columns wide and `min_height` lines tall, and the jar checks again when the window
changes size.

Turn a piece on or off while Neovim runs with `toggle()`. It takes the name of the option:
`"position"`, `"badge"`, `"hints"`, `"numbers"`, `"folds"` or `"scrollbar"`. Any other name is an
error.

```lua
require("pantry.search").toggle("hints")
```

## While you type a search

With `'incsearch'` on, the labels appear for the pattern as you type it, before you press Enter. The
position shows how many matches Enter would give.

With `complete = true`, the jar also opens Neovim's word suggestions by themselves while you type a
`/` or `?` search. It is off by default. It stays off in a buffer over 5000 lines, where finding
the words would stall the typing. The words come from the buffer. Nothing is chosen until you ask:

| Key                 | Action                                                   |
| ------------------- | -------------------------------------------------------- |
| `<Tab>`             | Take the next suggestion                                 |
| `<S-Tab>`           | Take the previous suggestion                             |
| `<C-n>` and `<C-p>` | The same as `<Tab>` and `<S-Tab>` while the menu is open |
| `<CR>`              | Search for the text on the command line, as always       |
| `<Up>` and `<Down>` | Recall searches from the history, as always              |

These keys are Neovim's own. The jar maps none. For the menu to open with nothing chosen, the jar
sets `'wildmode'` to `noselect,full` while the search command line is open, and puts your value back
when it closes. It never does this on the `:` command line.

When you cancel a search with `<Esc>`, the jar puts the last search pattern and the highlighting
back as they were before you started to type.

## When a search wraps

When `n`, `N`, `*`, `#` or a new search wraps and moves the cursor, the jar warns. It says
`Search hit the bottom and continued at the top` or the opposite. A counted repeat such as `2n`
can also warn if it makes a full lap back to the same match.

The jar flashes the match if the cursor lands on its text. An end offset such as `/foo/e` still
lands on the match. An offset that lands outside a match gives only the warning.

## Limit the search

Two scopes limit which matches count. The hints, the position, the numbers, the scrollbar, the list
and the quickfix list show only the matches inside the scope.

While a scope is on, the count names it in the position, the badge and `status()`, such as
`2/5 comments`, `1/3 in block` or `1/2 code in block`. With no match in the scope, the count shows
`0/0 comments`.

- `syntax(kind)` keeps the matches in one kind of text: `"code"`, `"comments"`, `"strings"` or
  `"all"`. Without an argument it moves to the next kind in that order. It applies to every buffer.
  Any other kind is an error, and the scope stays as it was.
- `here()` keeps the matches inside the function or block under the cursor. Call it again to go back
  to the whole buffer. It applies to the current buffer, and it moves with the text as you edit.

Both read the buffer through Neovim's built-in tree-sitter. `syntax()` needs tree-sitter
highlighting on in the buffer, and `here()` needs a parser for its language. Each says which scope
is now on. Setting a scope's option to `false` also lifts the limit it has set.

Sorting the matches by kind takes time in a large buffer. Like the count, `syntax()` stops after
about 20 milliseconds, and the count shows the total as `>N`. It never waits for tree-sitter to read
the buffer again after an edit: until it has, the count shows `>0`. `next()` and `prev()` test one
match at a time from the cursor, so they stay quick in a large buffer.

Neovim's own `n` and `N` do not know the scope and stop on every match. `next()` and `prev()` stop
only on the matches inside it. They take a count, follow `'wrapscan'`, and go the same way as `n`
and `N`. They do not move for a pattern that can span lines.

## Go to a match by its number

`go(n)` jumps to match `n`, counted inside the scope. A number past the last match goes to the last
match, and a number below 1 goes to the first. When there is no match, it says so. It does not move
for a pattern that can span lines. Map a key that passes the count you type:

```lua
vim.keymap.set("n", "<leader>sg", function()
  require("pantry.search").go(vim.v.count)
end)
```

With the numbers on, `12<leader>sg` takes you to the match that shows `12`.

## List the matches

`list()` opens a list of the matches in a split at the bottom, titled `matches for "pattern" (N)`.

- Each row starts with the line and the column of its match, such as `12:5`. Then it shows the
  text of the line without its indent. When a match takes in some of the indent, the row keeps
  that part. Only the match of the row is highlighted, and the rest keeps the syntax colours of
  the source line. Neovim's search highlight stays out of the list.
- The list opens on the row of the current match.
- Moving in the list shows each match in the window you came from. The cursor stays in the list.
- `<CR>` jumps to the match and closes the list. `<C-o>` then goes back to where you were.
- `q` closes the list and puts the window back as it was.
- A new `list()` replaces the open list.

`list({ all_buffers = true })` lists the matches of every listed buffer, grouped under file names.

The list buffer has the filetype `pantry-search`. The jar sets it last, so a `FileType pantry-search`
autocommand runs in the list window and can change its options or remap `q` and `<CR>`.

`quickfix()` puts the same matches in the quickfix list and opens it. It takes `all_buffers` too.

## Keys

The jar maps no keys. Map the ones you want:

```lua
local search = require("pantry.search")

vim.keymap.set("n", "n", search.next)
vim.keymap.set("n", "N", search.prev)
vim.keymap.set("n", "<leader>ss", search.syntax)
vim.keymap.set("n", "<leader>sh", search.here)
vim.keymap.set("n", "<leader>sl", search.list)
vim.keymap.set("n", "<leader>sq", search.quickfix)
vim.keymap.set("n", "<leader>sg", function()
  search.go(vim.v.count)
end)
vim.keymap.set("n", "<leader>sL", function()
  search.list({ all_buffers = true })
end)
vim.keymap.set("n", "<leader>st", function()
  search.toggle("hints")
end)
```

Map `n` and `N` if you want to stay inside a scope. Keep Neovim's keys for matches that span lines.

## Show the position in a statusline

`status()` returns the index and the total, such as `4/12`, and the scope, such as `2/5 comments`.
It returns `spans lines, not counted` for a pattern that can span lines, or an empty string when no
search is showing. The jar fires the `User` event `PantrySearch` only when that text changes.

```lua
vim.o.statusline = "%f %{v:lua.require'pantry.search'.status()}"

vim.api.nvim_create_autocmd("User", {
  pattern = "PantrySearch",
  command = "redrawstatus",
})
```

`status()` does not stop counting at `'maxsearchcount'`. The jar raises the option if its full total
is larger but no more than 9999. `disable()` restores your last value unless you changed it again.

## Colors

The jar draws with these highlight groups. A colorscheme can set its own colors for them.
`disable()` removes each link below that is still in place.

| Group                          | Draws                                    | Links to                    |
| ------------------------------ | ---------------------------------------- | --------------------------- |
| `PantrySearchHint`             | The key hints                            | `NonText`                   |
| `PantrySearchPosition`         | The position                             | `DiagnosticVirtualTextInfo` |
| `PantrySearchFold`             | The count on a closed fold               | `DiagnosticVirtualTextInfo` |
| `PantrySearchBadge`            | The badge                                | `CurSearch`                 |
| `PantrySearchNumber`           | The numbers                              | `LineNr`                    |
| `PantrySearchScrollbarTrack`   | The track of the scrollbar               | `PmenuSbar`                 |
| `PantrySearchScrollbarThumb`   | The thumb of the scrollbar               | `PmenuThumb`                |
| `PantrySearchScrollbar`        | A tick on a scrollbar row with matches   | `Search`                    |
| `PantrySearchScrollbarCurrent` | The tick of the current match            | `CurSearch`                 |
| `PantrySearchWrap`             | The flash after a wrap                   | `IncSearch`                 |
| `PantrySearchListMatch`        | The match of a list row                  | `CurSearch`                 |
| `PantrySearchListLine`         | The line and column of a list row        | `LineNr`                    |
| `PantrySearchListFile`         | A file name in a list of several buffers | `Directory`                 |
| `PantrySearchListTitle`        | The title of the list                    | `Title`                     |

## Options

Set an option to `false` to turn that piece off, or to `true` to turn it on.

| Option         | Default    | Meaning                                         |
| -------------- | ---------- | ----------------------------------------------- |
| `position`     | `true`     | The position on the line of the current match   |
| `badge`        | `false`    | The count at the top right corner of the window |
| `hints`        | `false`    | The key hints at the end of lines with a match  |
| `numbers`      | `false`    | The number after each match on screen           |
| `scrollbar`    | `false`    | The scrollbar, and the smallest window for it   |
| `folds`        | `true`     | The count on a closed fold                      |
| `preview`      | `true`     | The labels for a search while you type it       |
| `complete`     | `false`    | The word suggestions while you type a search    |
| `wrap_notice`  | `true`     | The warning and the flash when a search wraps   |
| `scope.syntax` | `true`     | `syntax()`                                      |
| `scope.here`   | `true`     | `here()`                                        |
| `list`         | `true`     | `list()` and `quickfix()`                       |
| `skip`         | `{ "qf" }` | Filetypes the jar draws nothing in              |
| `native_count` | `false`    | Neovim's own count, such as `[1/10]`            |
| `enabled`      | `true`     | Set to `false` to leave the jar out             |

`scrollbar = true` is the same as `scrollbar = { min_width = 80, min_height = 10 }`. `min_width`
counts the columns of text in the window, without the number and sign columns.
`scope = false` turns both scopes off. A list given to `skip` replaces the default list.

Each call to `setup()` starts again from these defaults and replaces what the last call set up. A
wrong option, such as `scrollbar = { min_width = "80" }`, is an error that names it:
`pantry.search.scrollbar.min_width`.

This lazy.nvim spec shows every option at its default, with a key for each function you can map.
`lazy = false` loads the jar at startup, so the counts and suggestions work before you press one of
the keys. Paste it and change what you want:

```lua
{
  "webdavis/pantry.nvim",
  lazy = false,
  opts = {
    search = {
      position = true,
      badge = false,
      hints = false,
      numbers = false,
      scrollbar = false,
      folds = true,
      preview = true,
      complete = false,
      wrap_notice = true,
      scope = { syntax = true, here = true },
      list = true,
      skip = { "qf" },
      native_count = false,
    },
  },
  keys = {
    { "n", function() require("pantry.search").next() end, desc = "Next match in the scope" },
    { "N", function() require("pantry.search").prev() end, desc = "Previous match in the scope" },
    { "<leader>ss", function() require("pantry.search").syntax() end, desc = "Next syntax scope" },
    { "<leader>sh", function() require("pantry.search").here() end, desc = "Search in this block" },
    { "<leader>sl", function() require("pantry.search").list() end, desc = "List the matches" },
    { "<leader>sq", function() require("pantry.search").quickfix() end, desc = "Matches to quickfix" },
    { "<leader>sg", function() require("pantry.search").go(vim.v.count) end, desc = "Go to match [count]" },
    { "<leader>st", function() require("pantry.search").toggle("hints") end, desc = "Toggle hints" },
  },
}
```

## Functions

Call these from a mapping or from the command line.

| Function         | What it does                                                                       |
| ---------------- | ---------------------------------------------------------------------------------- |
| `next()`         | Goes to the next match inside the scope, the way `n` goes.                         |
| `prev()`         | Goes to the previous match inside the scope, the way `N` goes.                     |
| `syntax(kind)`   | Sets the syntax scope, or moves to the next kind without an argument.              |
| `here()`         | Limits the search to the block under the cursor, or lifts that limit.              |
| `go(n)`          | Goes to match `n` inside the scope, or to the first or last when `n` is past them. |
| `list(opts)`     | Opens the list of matches. `opts.all_buffers` lists every buffer.                  |
| `quickfix(opts)` | Fills the quickfix list with the matches and opens it.                             |
| `status()`       | Returns the search count or notice for a statusline.                               |
| `toggle(piece)`  | Turns a piece on or off: its option, such as `"numbers"` or `"scrollbar"`.         |
| `disable()`      | Removes what `setup()` installed and closes the list. `setup()` brings it back.    |
| `is_enabled()`   | Returns `true` while the jar is set up and not disabled.                           |

Each function lives on the search module. For example, open the list:

```lua
require("pantry.search").list()
```
