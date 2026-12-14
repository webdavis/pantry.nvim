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
| `when`    | `"late"`           | When the plugin loads. See [When a plugin loads](#when-a-plugin-loads).                                                         |
| `setup`   | none               | A function that runs once, right after the plugin's files load.                                                                 |
| `wake`    | `true`             | `false` stops a `require` of the plugin's module from loading it.                                                               |
| `build`   | none               | A step that runs after an install or a change. See [Build steps](#build-steps).                                                 |

The list keeps its order. Plugins that load at the same moment load in list order. A plugin listed
twice keeps its first entry.

A mistake in the list does not stop setup. packtools shows one notice that names each wrong entry
and field, leaves that field out or skips that entry, and loads the rest. The same problems show in
`health`. A wrong packtools option, such as an unknown one, stops setup with an error that names it.

## When a plugin loads

| `when`                                    | The plugin loads                                                                |
| ----------------------------------------- | ------------------------------------------------------------------------------- |
| `"startup"`                               | during setup                                                                    |
| `"late"`                                  | once the first screen is drawn and Neovim waits for you; at once with no screen |
| `{ event = "FileType", pattern = "lua" }` | the first time one of the events fires for a matching pattern                   |

`event` is an event name or a list of them. `pattern` is optional, text or a list of text. The event
plugin's own autocommands then run for the event that loaded it, so a `BufReadPre` or `FileType`
plugin sees the file that woke it.

A plugin that loads after a file is open gets that file's `ftplugin/` and `indent/` files applied.
packtools reads every plugin's `ftdetect/` files at setup, so a plugin waiting for its file type still
gets that file type detected.

## Wake

With `wake = true`, the default, the first `require` of a module in the plugin's `lua/` folder loads
the plugin, runs its `setup`, then returns the module. A plugin that waits for an event therefore
still works when other code needs it first. Set `wake = false` for a plugin that must only load on its
`when`.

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
A step that fails shows a notice that names the plugin. `build(name)` runs one plugin's step again.

## Versions and the lock file

vim.pack writes the revision of each plugin to `nvim-pack-lock.json` in your config folder. Keep that
file with your config. A new machine then installs every plugin at the revision in the file.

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

| Action          | What it does                                                                                                                               |
| --------------- | ------------------------------------------------------------------------------------------------------------------------------------------ |
| `list()`        | One row per plugin: `name`, `state`, `source`, `version`, `when` and `loaded`.                                                             |
| `times()`       | One row per loaded plugin, slowest first: `plugin`, `ms` and `why` it loaded.                                                              |
| `log()`         | The lines of vim.pack's update log.                                                                                                        |
| `health()`      | Each problem: list mistakes, plugins not installed or no longer listed, missing folders, revisions on disk that differ from the lock file. |
| `update(names)` | Updates the named plugins, or every plugin with no names, without asking. Rows give each revision that changed.                            |
| `restore()`     | Puts every plugin at its lock file revision. It fetches only the plugins whose revision is not on disk yet.                                |
| `clean()`       | Deletes every installed plugin no longer in the list, except plugins added outside the list.                                               |
| `builds()`      | One row per build step run: `plugin`, `state` (`running`, `done` or `failed`) and `output`.                                                |
| `build(name)`   | Runs one plugin's build step again.                                                                                                        |

`state` in `list()` is `installed`, `missing`, `local`, `unlisted` (installed but no longer listed) or
`outside`. A row with a `message` field is a failure.

## The command line

`json(name)` prints one action's rows as one line of JSON. Start Neovim with your config and no
screen:

```sh
nvim --headless "+lua require('pantry.packtools').json('restore')" +qa
```

| Name                             | Prints                                                                                                                 |
| -------------------------------- | ---------------------------------------------------------------------------------------------------------------------- |
| `list`, `health`, `log`, `times` | that action's rows.                                                                                                    |
| `restore`                        | the restore rows, a row per plugin not installed, and a row per build step, after waiting for every build step to end. |
| `clean`                          | a row per plugin deleted, and a row per failure.                                                                       |

Neovim exits with 1 when the name is not one of these, or when a `restore` or `clean` row failed.
Setup itself installs any plugin from the lock file that is not on disk yet, so `restore` on an empty
data folder installs everything at the lock file's revisions and runs every build step once.

## Functions

| Function       | What it does                                                                                          |
| -------------- | ----------------------------------------------------------------------------------------------------- |
| `actions()`    | Gives the actions above.                                                                              |
| `json(name)`   | Prints an action's rows as JSON, as above.                                                            |
| `disable()`    | Removes the wake-up step, the event triggers, the late load and the build watch. Loaded plugins stay. |
| `is_enabled()` | Says whether the jar is set up and not disabled.                                                      |

Each setup starts again from its options: a plugin left out of the list is no longer woken or
loaded. Plugins already loaded stay loaded.
