# foyer

The foyer jar is a start screen. It shows your work in progress, your next tasks and the files you
opened last in the project, and each one opens on one key. The jar draws the screen itself and
needs no other plugin.

## Turn it on

Add `foyer` to your setup. It needs Neovim 0.12 or newer.

```lua
require("pantry").setup({ foyer = {} })
```

Call the setup while Neovim starts. A setup that runs later, such as one a plugin manager delays, is
too late for the start screen.

## When it shows

The screen shows when Neovim starts with nothing to edit:

- No file arguments.
- An empty buffer with no name.
- No piped input.
- No command to run, such as `+cmd`, `-c cmd` or `-S`.

File arguments are the ones Neovim was started with. A file that a plugin adds to the argument list
later does not count.

The screen stays away after `:restart`, because your session comes back. It shows after `:restart!`,
which brings nothing back.

The screen shows only when it has something to choose: a file, a task, a pin or an action. At start,
a screen with nothing to choose stays away, and Neovim keeps its empty buffer. `:Foyer` then says
`No project items` and keeps the buffer you are in. When only a slow task program can still bring
something, the screen opens when the program answers with tasks, as long as you are still in the
same buffer, in normal mode, and have not changed it. Turning foyer off or setting it up again stops
a screen that waits.

A float that is focused at start, such as a plugin's install window, keeps the focus. The screen
shows in the window under it.

To show it again at any other time, run `:Foyer`. The jar maps no key for it. This
[lazy.nvim](https://github.com/folke/lazy.nvim) spec suggests one. `lazy = false` keeps the setup at
startup, so the start screen still shows:

```lua
{
  "webdavis/pantry.nvim",
  lazy = false,
  opts = {
    -- Add your other jars here, such as rsi = {}.
    foyer = {
      tasks = { source = "TASKS.md", title = "Tasks", limit = 3 },
    },
  },
  keys = {
    { "<leader>h", "<cmd>Foyer<cr>", desc = "Show the foyer screen" },
  },
}
```

The screen waits for git, at most 150 ms, and then draws once. A task file is read, and a `source`
function is called, before that, so keep a `source` function quick. A task program runs in the
background, and its tasks fill the `Tasks` section when it answers. The line counts fill in when git
has measured them. A row that is drawn keeps its key. A row that comes late takes a digit that the
screen has not shown yet, and the cursor stays on the row it was on. When that row goes away, the
cursor moves to the nearest row. `Recent` waits for git status, so a changed file never shows first
as a recent file.

The screen sits near the top of its window, in the middle of its width. It moves back to the
middle when the window changes size. It is as wide as `width`. In a narrower window it leaves a
margin of three columns on each side. While it shows, the window shows nothing but the screen: no
line numbers, sign column, folds, fold column, status column, window bar, `list` marks, cursor line,
cursor column, color column, spelling marks, wrapped lines or `~` marks below the end. Your own
settings return when you close the screen or open a file.

The screen is a buffer named `pantry://foyer`, and its filetype is `pantry-foyer`. A statusline or
another plugin can skip it by that filetype. Only one screen shows at a time: showing it in one
window closes it in the others.

## What it shows

```text
   pantry.nvim   main ↑2 ↓1

   Changed (3)
   1  M  lua/pantry/foyer/screen.lua                                 +12 −4
      D  src/old_widget.lua                                              −2
   2  ?  review.txt

   Recent
   3  lib/account.lua
   4  lib/ledger.lua

   Tasks  TASKS.md
   5  Check payment totals
   6  Reconcile December payout

   Project files
   J  justfile
   a  AGENTS.md
   r  README.md

   q close   Enter open   j/k select
```

| Part            | What it shows                                                                   |
| --------------- | ------------------------------------------------------------------------------- |
| Header          | The project folder, then the branch and the commits ahead of and behind it      |
| `Changed`       | The uncommitted files of the repository, and how many there are                 |
| `Recent`        | The files under the project folder that you opened last and that still exist    |
| `Tasks`         | The first open tasks from the task source, and the name of the source           |
| `Project files` | The pinned files that exist in the project folder, then your actions            |
| Footer          | The keys of the screen                                                          |

The project folder is the git repository that the working directory is in. Outside a repository it
is the working directory, and the screen has no branch and no `Changed` section.

A section with nothing to show is left out. A file that is both changed and recent takes one row,
under `Changed`.

Each row of `Changed` shows:

- The status letter that `git status --short` shows: `M`, `A`, `D`, `R` or `?`. A renamed file is
  listed under its new name.
- The path inside the project.
- The lines it adds and removes, staged and unstaged together, against the right edge. A zero is not
  drawn.

A deleted file takes a dim row with no key, as there is nothing to open. Untracked files come after
every tracked change. An untracked folder takes one dim row, such as `node_modules/`, with no key.
Files that git ignores are not changes, so `Changed` never lists them, whatever `ignored` says.

The screen shows only what it knows. Until git answers, a row has no line counts. Untracked and
binary files have no line counts. The commits ahead of and behind the remote show only when they are
not zero.

A detached HEAD shows `detached at` and the short commit, such as `detached at 4dd910b`. A repository
with no commit yet shows its branch and `(no commits)`.

Each row of `Recent` shows the path inside the project. The files are in the order you opened them,
the last one first. With `ignored = false`, files that git ignores are left out. Git is asked in the
background, and the section appears when it answers. Outside a git repository the option does
nothing.

A path too long for its row first loses its line counts. Then it loses whole folders from the left,
and `…/` stands for them. The file name stays whole while it can. The screen counts widths in screen
cells, so wide characters fit too.

## Keys

| Key                     | What it does                                              |
| ----------------------- | --------------------------------------------------------- |
| `<CR>`                  | Opens the row under the cursor                            |
| `1` to `9`, then `0`    | Open the row with that number                             |
| A pin or action letter  | Opens that pinned file, or runs that action               |
| `q`                     | Closes the screen and goes back to the buffer you were in |

The rows of `Changed`, `Recent` and `Tasks` are numbered together, from top to bottom: `1` to `9`,
then `0`. A row past the tenth has no number. The cursor starts on the first row that does
something, and moves only between such rows: files, tasks, pins and actions alike. `j`, `k`, the
arrow keys and `<CR>` work the same on each. The row under the cursor is lit. Opening a file closes
the screen. A digit with no row does nothing.

The screen fits the height of its window. While a task program has not answered yet, the screen
keeps room for a `Tasks` title and its first rows. When it is too tall, the blank lines above the
header, below it and above the footer go first. Then the longest sections lose rows, but each keeps
at least one. The title of a cut section says how many rows show, such as `Changed (7 of 13)`. Its
last row says how many more there are, such as `6 more`. Choose that row to show the whole section.
The footer always stays on screen: when the rows do not fit, it sits on the last line of the window.
The mouse wheel never moves the screen sideways, nor past its last line. `limit` caps the file rows
of `Changed` and `Recent` together, and a `Changed` section cut by `limit` reads the same way.

A letter that a pin or an action uses does only that in the screen. The default pin `J` opens
`justfile`.

## Tasks

`tasks.source` says where the tasks come from. It is one of three things:

| `source`                   | What it means                                                               |
| -------------------------- | --------------------------------------------------------------------------- |
| Text, such as `"TASKS.md"` | A task file. Always a file, never a shell command.                          |
| A list of words            | A program and its arguments, run in the project folder in the background.   |
| `function(root)`           | Called with the project folder. It returns text, a list of words, or `nil`. |

The default is `"TASKS.md"`.

### A task file

A task file is read from the project folder when its path is relative. A path that starts with `/`
or `~` is used as it is, with `~` standing for your home folder. A task is a list item with an empty
box: `- [ ]`, `* [ ]`, `+ [ ]` or `1. [ ]`. It may be indented. A task row opens the file at the line
of the task. A missing file has no tasks, and the section stays out.

`map` reads only the output of a program. With a task file, the section says
`map reads only the output of a command`.

### A task program

The program's output becomes the list of tasks. Each task is a table:

| Field      | Type             | Meaning                                                               |
| ---------- | ---------------- | --------------------------------------------------------------------- |
| `text`     | string           | The task. The only field a task needs.                                |
| `due`      | string           | Drawn against the right edge, such as `today` or `fri`.               |
| `priority` | string or number | Drawn after `due`. `1` reads `P1`.                                    |
| `path`     | string           | The file the task opens, from the project folder when it is relative. |
| `line`     | integer          | The line of `path` the task opens at.                                 |

A task can carry fields of its own, such as an id. They reach `open` untouched. A line break inside
`text` or `due` becomes a space, so each task stays on one row.

A program that prints a JSON list of these tables needs nothing else. Say a made-up `chores` program
prints this:

```json
[{ "text": "Fix the exit", "due": "today", "priority": 1, "path": "TASKS.md", "line": 3 }]
```

Then this is the whole setup:

```lua
require("pantry").setup({
  foyer = {
    tasks = { source = { "chores", "list", "--json" } },
  },
})
```

A program that prints other JSON needs a `map` that turns it into tasks. Say `chores` prints
`{ "items": [{ "title": "Fix the exit", "when": "today" }] }`:

```lua
require("pantry").setup({
  foyer = {
    tasks = {
      source = { "chores", "list", "--json" },
      map = function(data)
        return vim.tbl_map(function(item)
          return { text = item.title, due = item.when }
        end, data.items)
      end,
    },
  },
})
```

`map(data, root)` is given the project folder, and `data`: the decoded JSON when the output is JSON,
or the output as text when it is not.

### A source function

`source(root)` is given the project folder and returns a task file, a program, or `nil`. `nil` means
this project has no tasks, and the section stays out:

```lua
source = function(root)
  if vim.fn.filereadable(root .. "/.chores") == 1 then
    return { "chores", "list", "--json", "--project", root }
  end
end,
```

### Opening a task

A task opens its `path` at its `line`. A task without a `path` takes a dim row with no key. To open
tasks another way, give `open(task, root)` a function. It is given the task, with its own fields,
and the project folder:

```lua
open = function(task, root)
  vim.cmd.edit(root .. "/notes/" .. task.text .. ".md")
end,
```

### When the task source fails

A failure never stops the screen and never slows the start. The `Tasks` section shows one dim line
that says what failed:

| What went wrong                               | The line                                                                        |
| --------------------------------------------- | ------------------------------------------------------------------------------- |
| The program cannot start                      | `could not run chores: ENOENT: no such file or directory …`                     |
| The program exits with an error               | `chores failed with exit code 2: ` and the first line it wrote to stderr        |
| The output is not JSON, and no `map` reads it | `chores printed no JSON`                                                        |
| `map` raises an error                         | `map failed: ` and the error                                                    |
| The JSON or `map` gives no list               | `chores gave no task list` or `map gave no task list`                           |
| A task has no `text`                          | `task 2 from chores has no text`                                                |
| A task field is of the wrong kind             | `task 2 from chores has a bad due`, and so on for `priority`, `path` and `line` |
| The `source` function raises an error         | `source failed: ` and the error                                                 |
| The `source` function returns no file or list | `source gave no file or argv`                                                   |
| `map` is set for a task file                  | `map reads only the output of a command`                                        |

## Add keys of your own

An action is a letter, a description and a function. Each action is a row under `Project files`,
after the pins, with its letter:

```lua
require("pantry").setup({
  foyer = {
    actions = {
      n = { desc = "new file", action = vim.cmd.enew },
      x = { desc = "quit", action = vim.cmd.quit },
    },
  },
})
```

Give each action a letter that no pin uses.

## File icons

The screen draws no file icons on its own. `icon` takes a function that is given the path of a file
and returns a glyph and a highlight group. The glyph goes before the path:

```lua
require("pantry").setup({
  foyer = {
    icon = function(path)
      return path:match("%.lua$") and "λ" or nil, "Special"
    end,
  },
})
```

A function that returns no glyph leaves that file without an icon.

## Colors

Each part has its own highlight group. Each group links to a standard group, and a colorscheme can
set its own color for it. The jar never changes a color that you or a colorscheme set. Names, keys
and status letters are drawn in `Normal`.

| Group                  | Links to     | Colors                                                                    |
| ---------------------- | ------------ | ------------------------------------------------------------------------- |
| `PantryFoyerTitle`     | `Title`      | The folder name and the section titles                                    |
| `PantryFoyerContext`   | `Comment`    | The branch, the counts, the task source, rows that do nothing, the footer |
| `PantryFoyerCursorRow` | `CursorLine` | The row under the cursor                                                  |

## Options

| Option      | Default                                                                | Meaning                                                                 |
| ----------- | ---------------------------------------------------------------------- | ----------------------------------------------------------------------- |
| `limit`     | `9`                                                                    | The most file rows to show, changed and recent together                 |
| `width`     | `74`                                                                   | The width of the screen in columns                                      |
| `hint`      | `true`                                                                 | Set to `false` to leave out the footer                                  |
| `icon`      | none                                                                   | A function from a path to a glyph and a highlight group                 |
| `untracked` | `true`                                                                 | Set to `false` to leave untracked files off the screen                  |
| `ignored`   | `false`                                                                | Set to `true` to keep the files git ignores in `Recent`                 |
| `tasks`     | `{ source = "TASKS.md", title = "Tasks", limit = 3 }`                  | The task source, below. `false` leaves the section out                  |
| `pins`      | `{ r = "README.md", a = "AGENTS.md", t = "TASKS.md", J = "justfile" }` | A letter for each pinned file. `false` leaves the row out               |
| `actions`   | `{}`                                                                   | A letter for each action: `{ desc = string, action = function }`        |
| `autoopen`  | `true`                                                                 | Set to `false` to show the screen only from `:Foyer` or `open()`        |
| `enabled`   | `true`                                                                 | Set to `false` to leave the jar out                                     |

`tasks` takes these fields:

| Field    | Default      | Meaning                                                                               |
| -------- | ------------ | ------------------------------------------------------------------------------------- |
| `source` | `"TASKS.md"` | A task file, a program as a list of words, or `function(root)` giving either or `nil` |
| `map`    | none         | `function(data, root)` that turns a program's output into a list of tasks             |
| `open`   | none         | `function(task, root)` that opens a task                                              |
| `title`  | `"Tasks"`    | The title of the section                                                              |
| `limit`  | `3`          | The most tasks to show                                                                |

The `Tasks` title names the task file, or the program.

A pin that you add joins the defaults. To drop a default pin, set its letter to `false`:

```lua
require("pantry").setup({
  foyer = {
    pins = { n = "NOTES.md", a = false },
  },
})
```

A pin letter must be one letter other than `j`, `k` and `q`, which move and close. So must an action
letter. An action cannot use a letter that a pin uses.

### Setting it up again

Each setup starts again from the defaults. It replaces the setup before it, rather than adding to
it, and first removes what that setup put in place: the start autocommands, `:Foyer` and the links
of the highlight groups. It also closes the screen when the screen is open.

Setup checks every option before it puts anything in place. A bad value stops setup with an error
that names the option, such as `pantry.foyer.tasks.limit: expected an integer of at least 0`, and the
setup before it stays as it was. `width` must be a whole number of at least 1. `limit` and
`tasks.limit` must be whole numbers of at least 0.

`enabled = false` leaves the jar out, as it does for every jar. pantry then does not set it up, and
`:checkhealth pantry` does not list it. A later setup with `enabled = false` undoes an earlier one,
whether it comes through `require("pantry").setup` or `require("pantry.foyer").setup`.

`:checkhealth pantry` says whether foyer is on. When foyer is on, it also says whether git is
installed. Without git, the screen shows no branch and no `Changed` section. `Recent` then lists
files that git ignores. The report warns about this.

## Functions

Call this from a mapping or from the command line.

| Function       | What it does                                                                                      |
| -------------- | ------------------------------------------------------------------------------------------------- |
| `open()`       | Shows the screen in the current window, unless it already shows it or there is nothing to choose. |
| `close()`      | Closes the screen and goes back to the buffer you were in.                                        |
| `disable()`    | Undoes everything setup put in place, and closes the screen.                                      |
| `is_enabled()` | Says whether the jar is set up and not disabled.                                                  |

`:Foyer` calls `open()`. A float, or a window with `winfixbuf` set, cannot take the screen. `open()`
then shows it in the window you were in before, or in another window with a file, and moves you
there. When there is none, it says `No window here can show the foyer screen`.
