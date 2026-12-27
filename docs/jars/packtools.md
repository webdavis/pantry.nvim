# packtools

The packtools jar installs your plugins with Neovim's own `vim.pack` and loads each one when it is
needed: at startup, after the first screen, on an event, or the first time its Lua module is
required. It runs a plugin's build step when the plugin is installed or changed, and gives its list,
updates, restore, clean-up, load times and health as plain data, also as JSON from the command line.

## Turn it on

Add `packtools` to your setup with your plugin list. It needs Neovim 0.12 or newer, and `git` for
plugins that are not local folders.

```lua
require("pantry").setup({
  packtools = {
    plugins = {
      { src = "catppuccin/nvim", name = "catppuccin", when = "startup" },
      "tpope/vim-repeat",
      { src = "saghen/blink.cmp", version = vim.version.range("1.*"), when = { event = "InsertEnter" } },
    },
  },
})
```

pantry.nvim itself has to be on the path before this runs, so add it with `vim.pack.add` first:

```lua
vim.pack.add({ "https://github.com/webdavis/pantry.nvim" })
require("pantry").setup({ packtools = { plugins = { ... } } })
```

A plugin added this way, before setup, counts as added outside the list. See
[Plugins added outside the list](#plugins-added-outside-the-list).

## The plugin list

`plugins` is a list. Each item is either text, which is the plugin's source, or a table with these
fields:

| Field     | Default            | Meaning                                                                                                                         |
| --------- | ------------------ | ------------------------------------------------------------------------------------------------------------------------------- |
| `src`     | none               | Where to get the plugin: `owner/repo` on GitHub, any `git clone` address, `file:///…`, or an absolute path to a git repository. |
| `dir`     | none               | A local folder to use as it is. vim.pack does not manage it. Set `src` or `dir`, not both.                                      |
| `name`    | the last path part | The plugin's name, its folder name under vim.pack, and its name in the lock file.                                               |
| `version` | the default branch | A branch, tag or commit as text, or a `vim.version.range()`.                                                                    |
| `hold`    | none               | Why the plugin is held at its `version`, as text. `list()` and `health()` show it. Needs `version`.                             |
| `when`    | `"late"`           | When the plugin loads. See [When a plugin loads](#when-a-plugin-loads).                                                         |
| `setup`   | none               | A function that runs once, right after the plugin's files load.                                                                 |
| `wake`    | `true`             | `false` stops a `require` of the plugin's module from loading it.                                                               |
| `build`   | none               | A step that runs after an install or a change. See [Build steps](#build-steps).                                                 |
| `keys`    | none               | Keys that load the plugin when pressed. See [Keys](#keys).                                                                      |
| `cmds`    | none               | Command names that load the plugin when used. See [Commands](#commands).                                                        |

The list keeps its order. Plugins that load at the same moment load in list order. A plugin listed
twice keeps its first entry.

A mistake in the list does not stop setup. packtools leaves that field out or skips that entry, and
loads the rest. The same goes for a plugin vim.pack could not install. It shows one notice: the
problem itself, or with several, how many and where, such as
`packtools: 3 problems (flash, oil, list); see actions().health()`. With a screen the notice is cut to
fit on the message line, so no Press ENTER prompt stops Neovim, and while Neovim starts it waits until
Neovim has started. With no screen the notice is printed whole. `health` gives every problem in full.
A wrong packtools option, such as an unknown one, stops setup with an error that names it.

## When a plugin loads

| `when`                                    | The plugin loads                                                                |
| ----------------------------------------- | ------------------------------------------------------------------------------- |
| `"startup"`                               | during setup                                                                    |
| `"late"`                                  | once the first screen is drawn and Neovim waits for you; at once with no screen |
| `"used"`                                  | only when used: a key, a command, a `require` of its module, or `load(name)`    |
| `{ event = "FileType", pattern = "lua" }` | the first time one of the events fires for a matching pattern                   |

`event` is an event name or a list of them. `pattern` is optional, text or a list of text. The event
plugin's own autocommands then run for the event that loaded it, so a `BufReadPre` or `FileType`
plugin sees the file that woke it.

With a screen, the `"late"` plugins load in list order, one per turn of Neovim's event loop, so a key
you type meanwhile is handled after the plugin loading then, not after all of them. A key, a command
or a `require` that needs a plugin not yet loaded loads that plugin at once. With no screen they all
load at once.

A plugin that loads after a file is open gets that file's `ftplugin/` and `indent/` files applied.
packtools reads every plugin's `ftdetect/` files at setup, so a plugin waiting for its file type still
gets that file type detected.

## Wake

With `wake = true`, the default, the first `require` of a module in the plugin's `lua/` folder loads
the plugin, runs its `setup`, then returns the module. A plugin that waits for an event therefore
still works when other code needs it first. Set `wake = false` for a plugin that must only load on its
`when`.

## Keys

`keys` is a list. Each key is `{ lhs, rhs }` with these optional fields: `desc`, `mode` (text or a
list, `"n"` when left out), and `silent`, `nowait` and `expr` (true or false).

```lua
{
  src = "gbprod/yanky.nvim",
  when = "used",
  keys = {
    { "p", "<Plug>(YankyPutAfter)", mode = { "n", "x" }, desc = "Put after" },
    { "P", "<Plug>(YankyPutBefore)", mode = { "n", "x" }, desc = "Put before" },
    { "<c-p>", "<Plug>(YankyPreviousEntry)", desc = "Previous yank" },
    { "<leader>yh", function() require("yanky").history() end, desc = "Yank history" },
  },
},
```

At setup each key becomes one real mapping, with its `desc`. Pressing it loads the plugin if it has
not loaded, then runs `rhs`:

- A function is called after the load. With `expr = true`, what it returns runs as keys; such a key
  loads its plugin while Neovim evaluates the expression, so that plugin's `setup` cannot change text
  or windows. `expr` needs a function: a key with text and `expr = true` is refused.
- Text, such as `<cmd>Git<cr>` or `<Plug>(…)`, runs as keys, other mappings included, exactly as a
  mapping to that text would: a count, a register, a visual selection, an operator waiting for its
  motion, and `.` all work. On the first press the mapping returns a `<Plug>(packtools-load-N)`
  mapping that loads the plugin, then the register, the count, the visual selection or the operator,
  then the text. The plugin's `setup` therefore runs as an ordinary command and may open windows or
  change text. After the first press the mapping returns the text alone. Nothing you typed is typed
  again. These `<Plug>` mappings show in `:map`.

A bad key is a problem that names the plugin and the key's place. The other keys still map. A key that
two entries claim in the same mode stays with the first; the second gets a problem that names both
plugins.

A new setup or `disable()` removes each of these mappings, except one you have mapped again since, and
each `<Plug>` mapping packtools made.

## Commands

`cmds` is a list of command names. At setup each becomes a stand-in user command, so Neovim finds it
even when another command starts with the same name, such as `Gitsigns` for `Git`. The first use of a
stand-in removes it, loads the plugin and runs the same command line again, so Neovim reads it
against the plugin's own command: range or count, bang, arguments, modifiers and a `|` behave as if
the plugin had been loaded all along. Nothing is typed again. When the plugin did not define the
command, a notice names the plugin.
A command name that two entries list stays with the first; the second gets no stand-in for it and a
problem that names both plugins.

Before the load, a stand-in reads its range as lines of the buffer, as most commands do. So a count
past the last line, such as `:99Git` in a short buffer, is refused with `E16`, and for a plugin command
that counts something other than lines, such as buffers, `$` means the last line.

The first use is always read as a typed command line, even when Lua calls it with `nvim_cmd()` or
`vim.cmd.Git({ args = … })`: the arguments are joined with spaces, so a `|` inside one ends the
command for a plugin command that allows a `|`, and a first argument may be taken as a register.

```lua
{ src = "tpope/vim-fugitive", when = "used", cmds = { "Git", "G" } },
```

Completing a stand-in's arguments loads the plugin and offers the plugin command's completions. When
the plugin loads in any way, by a command, a key, an event, `load(name)` or a `require`, packtools
removes all of its stand-ins before Neovim reads its files, so a plugin that defines a command without
`!`, or only when it does not exist, still defines it. A new setup or `disable()` removes each
stand-in that is still there.

A plugin already loaded when setup reaches its commands, such as a `"startup"` plugin or a `"late"`
plugin with no screen, or one that was on the path before setup gets no stand-in: Neovim reads its
files after the init file and they may refuse to define a command that exists. Its commands load it
through Neovim's `CmdUndefined` event instead. A listed name that is already a command, such as one
you defined before setup, gets no stand-in either and is a problem that names the plugin and the
command.

A plugin with neither a Lua module, a key nor a command can also be loaded with `load(name)`.

A command from `cmds`, or `load(name)`, used in the init file after setup loads the plugin with its
`plugin` and `after/plugin` files at once, so its commands exist on the next line; Neovim then does not
read those files a second time. A `when = "startup"` plugin has loaded during setup, so `load(name)`
does nothing for it and Neovim reads its `plugin` files after the init file; a command of it listed in
`cmds` still reads them at once when the init file uses it.

A `:runtime` in the init file after that still runs those files. packtools skips Neovim's own read
with a `SourceCmd` autocommand for each file, so a `SourceCmd` of your own that matches one of them
makes Neovim read it again at startup.

## Build steps

`build` runs after vim.pack installs the plugin or changes its revision, never at an ordinary
startup. It can be:

- text, a shell command run in the plugin's folder with your `shell`;
- a list of arguments, run in the plugin's folder without a shell;
- a Lua function, called with `{ name = …, path = … }` after packtools loads the plugin.

```lua
{ src = "avante-corp/avante.nvim", build = "make" },
{ src = "linw1995/nvim-mcp", build = "cargo install --locked --path ." },
{ src = "saghen/blink.nvim", build = { "cargo", "build", "--release" } },
{
  src = "nvim-treesitter/nvim-treesitter",
  when = "startup",
  build = function()
    vim.cmd("TSUpdate")
  end,
},
```

A step has no time limit. Its output and whether it worked are kept as rows that `builds()` gives.
With a screen, a line names the plugin when its step starts and another when it ends. A step that fails
shows a notice that names the plugin. A step stopped by a signal has failed, and its output says so.
`build(name)` runs one plugin's step again.
packtools records, under `stdpath("state")`, the revision each plugin's step last succeeded at. A step
that has not succeeded at the installed revision, because it failed or Neovim quit while it ran, is
due: `restore` runs every due step. A Neovim with no screen waits for running steps before it quits.

## Versions and the lock file

vim.pack writes the revision of each plugin to its lock file: the file `'packlockfile'` names, or
`nvim-pack-lock.json` in your config folder on Neovim 0.12. Set the option before the first
`vim.pack` call, which may be the `vim.pack.add()` that installs pantry itself, not only before
`require("pantry.packtools").setup()`. Keep that file with your config.
A new machine then installs every plugin at the revision in the file.

`version` takes text or a range:

```lua
{ src = "nvim-mini/mini.nvim", version = "stable" },
{ src = "saghen/blink.cmp", version = vim.version.range("1.*") },
```

## Local plugins

`dir` uses a folder as it is, for a plugin you are writing. packtools puts it on the path when it
loads and never installs, updates or deletes it. `src` with a `file:///…` address or an absolute path
installs a copy through vim.pack, as any other source.

## Plugins added outside the list

A plugin that `vim.pack.add` added before setup, such as pantry.nvim itself, shows in `list` with the
state `outside`. `health` flags nothing for it, and `clean` never deletes it. `update` and `restore`
include it. When you also list it, setup neither adds it again nor sources its files again, and its
`setup` still runs.

## Actions

`require("pantry.packtools").actions()` gives these functions. Each returns a list of rows.

| Action          | What it does                                                                                                                                                                                                      |
| --------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `list()`        | One row per plugin: `name`, `state`, `source`, `version`, `hold`, `when` and `loaded`.                                                                                                                            |
| `times()`       | One row per loaded plugin, slowest first: `plugin`, `ms` and `why` it loaded.                                                                                                                                     |
| `log()`         | The lines of vim.pack's update log.                                                                                                                                                                               |
| `health()`      | Each problem: list mistakes, install failures, plugins not installed or no longer listed, missing folders, revisions on disk that differ from the lock file, and lock file addresses that differ from the list's. Each held plugin adds a row with `info = true`, which is not a problem. |
| `update(names)` | Updates the named plugins, or every plugin with no names, without asking. Rows give each revision that changed.                                                                                                   |
| `restore()`     | Puts every plugin at its lock file revision. It fetches only the plugins whose revision is not on disk yet.                                                                                                       |
| `clean()`       | Deletes every installed plugin no longer in the list, except plugins added outside the list. While the list has a problem it deletes nothing and gives one row saying so.                                         |
| `builds()`      | One row per build step run: `plugin`, `state` (`running`, `done` or `failed`) and `output`.                                                                                                                       |
| `build(name)`   | Runs one plugin's build step again.                                                                                                                                                                               |
| `bootstrap()`   | What `json('restore')` gives: `restore()`, then every due build step, waiting for every step; rows for the restore, each plugin not installed and each build step.                                                |
| `build_due()`   | What `json('build')` gives: runs every due build step that has not run in this Neovim, waits for them and gives a row per build step run.                                                                         |

`state` in `list()` is `installed`, `missing`, `local`, `unlisted` (installed but no longer listed) or
`outside`. A row with a `message` field is a failure.

## The command line

`json(name)` prints one action's rows as one line of JSON. Start Neovim with your config and no
screen:

```sh
nvim --headless "+lua require('pantry.packtools').json('restore')" +qa
```

| Name                             | Prints                                                                                                                                            |
| -------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------- |
| `list`, `health`, `log`, `times` | that action's rows.                                                                                                                               |
| `restore`                        | the restore rows, a row per plugin not installed, and a row per build step, after running every due build step and waiting for every step to end. |
| `build`                          | a row per build step run, after running each due step that has not run in this Neovim and waiting for them to end.                                |
| `clean`                          | a row per plugin deleted, and a row per failure.                                                                                                  |

Neovim exits with 1 when the name is not one of these, or when a `restore`, `build` or `clean` row
failed.
While `restore` or `build` waits for build steps, a line on stderr names each step still running and
for how long, such as `packtools: still building avante.nvim (4m30s)`; stdout holds only the JSON. The
line comes every 30 seconds, or every `n` seconds with `json(name, { progress_seconds = n })`.
Setup itself installs any plugin from the lock file that is not on disk yet, so `restore` on an empty
data folder installs everything at the lock file's revisions and runs every build step once; `restore`
does not run again a step that failed during that install.

vim.pack installs a plugin missing from disk from the address in the lock file, and installs every
plugin the lock file holds, listed or not. `health` flags a lock file address that differs from the
list's; `update` on that plugin sets the list's address in the lock file. `clean` then deletes a
plugin that is in the lock file but not in the list, from disk and from the lock file.

## Functions

| Function       | What it does                                                                                                               |
| -------------- | -------------------------------------------------------------------------------------------------------------------------- |
| `actions()`    | Gives the actions above.                                                                                                   |
| `window()`     | Opens the plugins window, described below.                                                                                 |
| `json(name)`   | Prints an action's rows as JSON, as above.                                                                                 |
| `load(name)`   | Loads a listed plugin now if it has not loaded. A name that is not listed is a problem notice.                             |
| `disable()`    | Removes the wake-up step, the event and command triggers, the keys, the late load, the build watch. Loaded plugins stay.   |
| `is_enabled()` | Says whether the jar is set up and not disabled.                                                                           |

Each setup starts again from its options: a plugin left out of the list is no longer woken or
loaded, by its keys or by `load(name)`. Plugins already loaded stay loaded.

## The window

`require("pantry.packtools").window()` opens a float with three views. `]v` and `[v` switch views, `q`
closes it, and the cursor moves as in any buffer. Each view has its own keys, shown at the bottom.

- **Plugins**: every plugin by when it loaded, with its size on disk, revision and load time. A narrow
  window drops the size, then the revision. `u` updates, `K` shows the log, `r` restores the version
  before the last update, `x` deletes a plugin no longer listed, `gx` opens its web page and `gf` its setup file.
- **Update**: fetches the new commits once you open it and shows how many plugins it has fetched. It lists
  breaking updates first, each plugin with its newest commits, then the plugins it could not check, the
  held, the skipped and the ones up to date. `u` updates the plugin under the cursor, `s` skips it for this
  window and `U` updates every plugin that is neither held nor skipped.
- **Health**: the errors, warnings and notes of `health()`, under the Neovim version. `gf` opens the setup
  file that names the plugin and `r` runs the checks again.

Every change asks first. A held plugin is never updated, and opening a view changes no plugin.
