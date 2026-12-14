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

File arguments are the ones Neovim was started with. A file that a plugin adds to the argument list
later does not count.

The screen stays away after `:restart`, because your session comes back. It shows after `:restart!`,
which brings nothing back.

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

The screen is drawn at once. Git and a task program run in the background, and their parts appear
when they answer. A task file is read, and a `source` function is called, while the screen opens,
so keep a `source` function quick.

The screen sits in the middle of its window, and moves back to the middle when the window changes
size. It is as wide as `width`, or as the window when the window is narrower. While it shows, the
window shows nothing but the screen: no line numbers, sign column, fold column, status column,
window bar, `list` marks, cursor line, cursor column, color column, spelling marks, wrapped lines or
`~` marks below the end. Your own settings return when you close the screen or open a file.

The screen is a buffer named `pantry://foyer`, and its filetype is `pantry-foyer`. A statusline or
another plugin can skip it by that filetype. Only one screen shows at a time: showing it in one
window closes it in the others.

## What it shows

```text
  dotfiles   ~/workspaces/Ivy/webdavis/dotfiles
   main   ↑0 ↓0   last commit 20 min ago · Merge pull request #171

╭─ Work in progress ───────────────────────────────── 4 files · +46 −20 ─╮
│  1  ● modified  lua/plugins/pantry.lua              +40 −3   ▰▰▰▰▱  2m │
│  2  ✓ staged    .chezmoiremove                      +6       ▰▱▱▱▱  1h │
│  3  ✗ deleted   lua/plugins/hlslens.lua                 −17  ▰▰▱▱▱     │
│  4  ✚ new       docs/ideas/foyer.md                      untracked  3h │
╰────────────────────────────────────────────────────────────────────────╯

╭─ Tasks ───────────────────────────────────────── from chores · 2 open ─╮
│  5  ☐ Fix having to press Enter to exit Neovim              today   P1 │
│  6  ☐ Review the pantry jars                                  fri   P3 │
╰────────────────────────────────────────────────────────────────────────╯

╭─ Recent in this project ───────────────────────────────────────────────╮
│  7  dot_config/nvim/lua/config/keymaps.lua                             │
│  8  dot_config/nvim/lua/config/autocmds.lua                            │
│  9  README.md                                                          │
╰────────────────────────────────────────────────────────────────────────╯

  Project files in ~/workspaces/Ivy/webdavis/dotfiles
   J  justfile    a  AGENTS.md    r  README.md    t  TASKS.md

  ↵ / 1–9 open · letters open project files · q close
```

| Part                     | What it shows                                                                                                    |
| ------------------------ | ---------------------------------------------------------------------------------------------------------------- |
| Header                   | The project folder and its path, then the branch, the commits ahead of and behind its remote and the last commit |
| `Work in progress`       | The uncommitted files of the repository                                                                          |
| `Tasks`                  | The first open tasks from the task source                                                                        |
| `Recent in this project` | The files under the project folder that you opened last and that still exist                                     |
| `Project files`          | The pinned files that exist in the project folder                                                                |
| Hint                     | The keys the screen has                                                                                          |

The project folder is the git repository that the working directory is in. Outside a repository it
is the working directory, and the screen has no branch, no remote, no last commit and no
`Work in progress` card.

A card with nothing to show is left out. A file that is both changed and recent takes one row, under
`Work in progress`.

Each row of `Work in progress` shows:

- The status in words: `modified`, `staged`, `deleted`, `new` or `renamed`. A renamed file is listed
  under its new name.
- The folder inside the project, then the file name.
- The lines it adds and removes, staged and unstaged together, and a bar of five cells for the size
  of the change.
- How long ago the file changed on disk.

Untracked files come after every tracked change and say `untracked` in place of their lines. An
untracked folder is listed as the files inside it. Files that git ignores are not changes, so this
card never lists them, whatever `ignored` says.

The summary in the top border counts every changed file, shown or not. It adds the lines of the
tracked changes once git has measured them. Untracked and binary files have no line count, so a
card of only those shows no line total.

The screen shows only what it knows. Until git answers, a row has no line counts and no bar. A file
dated in the future has no age, and a branch with no remote, or whose remote branch is gone, shows
no `↑ ↓` counts.

Each row of `Recent in this project` shows the folder inside the project and the file name. The
files are in the order you opened them, the last one first. With `ignored = false`, files that git
ignores are left out. Git is asked in the background, and the card appears when it answers. Outside
a git repository the option does nothing.

A path too long for its row loses its left end behind `…`. The file name stays whole while it can.
When even the file name does not fit, a `…` still stands for the folder.

## Keys

| Key          | What it does                                              |
| ------------ | --------------------------------------------------------- |
| `<CR>`       | Opens the row under the cursor                            |
| `1` to `9`   | Open the row with that number                             |
| A pin letter | Opens that pinned file                                    |
| `q`          | Closes the screen and goes back to the buffer you were in |

The rows of `Work in progress`, `Tasks` and `Recent in this project` are numbered together, from top
to bottom. The cursor starts on the first row and moves only from row to row. The row under the
cursor shows a bar at its left and a lit key. Opening a file closes the screen.

There are nine rows. When the open tasks and the file rows need more, the file rows give way. A
digit with no row does nothing.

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
of the task. A missing file has no tasks, and the card stays out.

`map` reads only the output of a program. With a task file, the card says
`map reads only the output of a command`.

### A task program

The program's output becomes the list of tasks. Each task is a table:

| Field      | Type             | Meaning                                                               |
| ---------- | ---------------- | --------------------------------------------------------------------- |
| `text`     | string           | The task. The only field a task needs.                                |
| `due`      | string           | Drawn as a chip, such as `today` or `fri`.                            |
| `priority` | string or number | Drawn against the right edge. `1` reads `P1`.                         |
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
this project has no tasks, and the card stays out:

```lua
source = function(root)
  if vim.fn.filereadable(root .. "/.chores") == 1 then
    return { "chores", "list", "--json", "--project", root }
  end
end,
```

### Opening a task

A task opens its `path` at its `line`, and does nothing without a `path`. To open tasks another way,
give `open(task, root)` a function. It is given the task, with its own fields, and the project
folder:

```lua
open = function(task, root)
  vim.cmd.edit(root .. "/notes/" .. task.text .. ".md")
end,
```

### When the task source fails

A failure never stops the screen and never slows the start. The `Tasks` card shows one dim line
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

An action is a letter, a description and a function. The actions are drawn as one row of keys:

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
set its own color for it. The jar never changes a color that you or a colorscheme set.

| Group                   | Links to         | Colors                                               |
| ----------------------- | ---------------- | ---------------------------------------------------- |
| `PantryFoyerTitle`      | `Title`          | The folder name and the card titles                  |
| `PantryFoyerPath`       | `Comment`        | The path in the header                               |
| `PantryFoyerBranch`     | `DiffAdd`        | The branch                                           |
| `PantryFoyerTracking`   | `Special`        | The commits ahead and behind                         |
| `PantryFoyerCommit`     | `Comment`        | The time of the last commit                          |
| `PantryFoyerBorder`     | `FloatBorder`    | The card borders                                     |
| `PantryFoyerSummary`    | `Comment`        | The summaries in the top borders                     |
| `PantryFoyerKey`        | `Pmenu`          | A key                                                |
| `PantryFoyerKeyCurrent` | `PmenuSel`       | The key of the row under the cursor                  |
| `PantryFoyerCursorRow`  | `CursorLine`     | The row under the cursor                             |
| `PantryFoyerCursorBar`  | `Special`        | The bar at the left of that row                      |
| `PantryFoyerModified`   | `Changed`        | `modified`                                           |
| `PantryFoyerStaged`     | `Added`          | `staged`                                             |
| `PantryFoyerDeleted`    | `Removed`        | `deleted`                                            |
| `PantryFoyerNew`        | `Special`        | `new`                                                |
| `PantryFoyerRenamed`    | `Changed`        | `renamed`                                            |
| `PantryFoyerDirectory`  | `Comment`        | The folder of a file                                 |
| `PantryFoyerName`       | `@markup.strong` | The name of a file                                   |
| `PantryFoyerAdded`      | `Added`          | The added lines, and a bar of mostly added lines     |
| `PantryFoyerRemoved`    | `Removed`        | The removed lines, and a bar of mostly removed lines |
| `PantryFoyerUntracked`  | `Comment`        | `untracked`                                          |
| `PantryFoyerTime`       | `Comment`        | How long ago a file changed                          |
| `PantryFoyerCheckbox`   | `Comment`        | The box before a task                                |
| `PantryFoyerDue`        | `DiffChange`     | The due chip                                         |
| `PantryFoyerPriority`   | `DiagnosticWarn` | The priority                                         |
| `PantryFoyerProblem`    | `Comment`        | The line that says what failed                       |
| `PantryFoyerLabel`      | `Comment`        | `Project files in` and the project path              |
| `PantryFoyerHint`       | `NonText`        | The hint                                             |

## Options

| Option      | Default                                                                | Meaning                                                                 |
| ----------- | ---------------------------------------------------------------------- | ----------------------------------------------------------------------- |
| `limit`     | `9`                                                                    | The most file rows to show, changed and recent together                 |
| `width`     | `74`                                                                   | The width of the screen in columns                                      |
| `hint`      | `true`                                                                 | Set to `false` to leave out the hint                                    |
| `icon`      | none                                                                   | A function from a path to a glyph and a highlight group                 |
| `untracked` | `true`                                                                 | Set to `false` to leave untracked files off the screen                  |
| `ignored`   | `false`                                                                | Set to `true` to keep the files git ignores in `Recent in this project` |
| `tasks`     | `{ source = "TASKS.md", title = "Tasks", limit = 3 }`                  | The task source, below. `false` leaves the card out                     |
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
| `title`  | `"Tasks"`    | The title of the card                                                                 |
| `limit`  | `3`          | The most tasks to show                                                                |

The summary of the `Tasks` card names the task file, or the program, and counts the open tasks.

A pin that you add joins the defaults. To drop a default pin, set its letter to `false`:

```lua
require("pantry").setup({
  foyer = {
    pins = { n = "NOTES.md", a = false },
  },
})
```

A pin letter must be one letter other than `q`, and so must an action letter. An action cannot use a
letter that a pin uses.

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
installed. Without git, the screen shows no branch, no commits and no `Work in progress` card.
`Recent in this project` then lists files that git ignores. The report warns about this.

## Functions

Call this from a mapping or from the command line.

| Function       | What it does                                                        |
| -------------- | ------------------------------------------------------------------- |
| `open()`       | Shows the screen in the current window, unless it already shows it. |
| `close()`      | Closes the screen and goes back to the buffer you were in.          |
| `disable()`    | Undoes everything setup put in place, and closes the screen.        |
| `is_enabled()` | Says whether the jar is set up and not disabled.                    |

`:Foyer` calls `open()`.
