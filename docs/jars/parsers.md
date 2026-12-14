# parsers

The parsers jar turns tree-sitter on for each file you open. When the parser for a language is
missing, the jar installs it and turns tree-sitter on once it is built.

## Turn it on

Add `parsers` to your setup. It needs Neovim 0.12 or newer.

```lua
require("pantry").setup({ parsers = {} })
```

## What it needs

The jar needs the `main` branch of
[nvim-treesitter](https://github.com/nvim-treesitter/nvim-treesitter). nvim-treesitter builds each
parser on your machine. See
[what it requires](https://github.com/nvim-treesitter/nvim-treesitter#requirements).

Without nvim-treesitter, setup says `pantry.parsers needs the main branch of nvim-treesitter`. The
jar then stays off.

## What it turns on

Setup does this for each buffer that is open and has a filetype. After that, the jar does it
when a buffer gets a filetype:

- It starts tree-sitter highlighting, unless `highlight = false`. Neovim still turns highlighting
  on for Lua, Markdown, help and query files.
- It sets `indentexpr` to nvim-treesitter's indent, unless `indent = false`.
- With `folds = true`, it sets `foldmethod` to `expr` and `foldexpr` to tree-sitter folds, in each
  window that shows the buffer.

The jar uses any parser that Neovim can load. This includes the parsers Neovim ships and parsers
that nvim-treesitter does not list.

## When a parser is missing

The jar asks nvim-treesitter which languages it can build. It reads that list again for each buffer,
so a language that an update adds is found.

- When the language is on the list, the jar installs its parser. Several buffers that wait for the
  same language cause one install.
- When the language is not on the list, the jar leaves the buffer alone. This covers the buffers
  that plugins make with filetypes of their own.

While a parser builds, the jar checks for it every half second. When it is built, the jar turns
tree-sitter on in every buffer that still waits. A buffer you delete while it waits is dropped, and
so is a buffer whose filetype changes while it waits.

The jar gives up after about 30 seconds. The next buffer with that filetype asks again.

## Install progress

The jar reports each install as a Neovim progress message. One install has one message, and the
message changes in place.

| When                                           | Message                                    |
| ---------------------------------------------- | ------------------------------------------ |
| A parser starts to install                     | `installing python…`                       |
| The parser is built                            | `python installed`                         |
| The jar gives up                               | `python did not install`                   |
| `ensure_installed` is installing               | `installing parsers 12 of 55`, with 21%    |
| The install succeeds with every parser there   | `55 parsers installed`                     |
| The install fails or ends with parsers missing | `53 of 55 parsers installed`, as a failure |

When parsers are missing at the end, the message names them, such as
`53 of 55 parsers installed, missing: go, zig`.

When every parser in `ensure_installed` is already installed, the jar shows nothing.

The progress shows in three places:

- The message area.
- A statusline, through `vim.ui.progress_status()`. It gives the percent of what is running. A
  single parser has no percent, so it counts as 0.
- Your terminal's own progress indicator, when the terminal has one.

Add it to a statusline:

```lua
vim.o.statusline = "%f %{%v:lua.vim.ui.progress_status()%}"
```

To hide the jar's own progress, set `progress = false`. nvim-treesitter may still print its own
install messages.

## Options

| Option             | Default                  | Meaning                                                 |
| ------------------ | ------------------------ | ------------------------------------------------------- |
| `ensure_installed` | none                     | A list of languages to install when the jar is set up   |
| `skip`             | `{ "checkhealth" }`      | A list of filetypes to leave alone                      |
| `progress`         | `true`                   | Set to `false` to hide the jar's own install progress   |
| `highlight`        | `true`                   | Set to `false` so the jar starts no highlighting        |
| `indent`           | `true`                   | Set to `false` to keep your own indent                  |
| `folds`            | `false`                  | Set to `true` to fold by tree-sitter                    |
| `enabled`          | `true`                   | Set to `false` to leave the jar out                     |

Folds are off by default. With Neovim's default `foldlevel`, every function is closed when a file
opens. With `folds = true`, also set `foldlevelstart = 99`, so files open unfolded.

`checkhealth` is skipped by default because its language is `vimdoc`. Tree-sitter would color a
health report as a help file.

Your `skip` list replaces the default. To add a filetype and keep the default, list both:

```lua
require("pantry").setup({
  parsers = {
    ensure_installed = { "lua", "python", "rust" },
    skip = { "checkhealth", "bigfile" },
  },
})
```

`enabled = false` leaves the jar out, as it does for every jar. pantry then does not set it up, and
`:checkhealth pantry` does not list it.

Setting the jar up again replaces the earlier setup. An install that the earlier setup was waiting
for no longer turns tree-sitter on. Its progress message ends as cancelled, with the text
`no longer waiting for python` or `no longer waiting for parsers`. nvim-treesitter finishes the
install. `disable()` does the same.

An option of the wrong type stops setup with an error that names it, such as
`pantry.parsers.skip`. An unknown option, such as a misspelled one, stops setup the same
way.

## Functions

| Function       | What it does                                                                 |
| -------------- | ---------------------------------------------------------------------------- |
| `disable()`    | Stops the jar and undoes its editor changes.                                 |
| `is_enabled()` | Says whether the jar is set up and not disabled.                             |

`disable()` stops only the highlighting that the jar started. It restores the options that the jar
changed, unless you changed them later. If Neovim does not report which window an API-created split
came from, the jar leaves that split's fold options alone.
