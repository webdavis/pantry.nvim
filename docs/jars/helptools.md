# helptools

The helptools jar gives every plugin a Vim help page. For a plugin without its own help, the page is
its README turned into help, followed by the plugin's commands, its settings with their defaults,
and its public functions. For a plugin that ships its own help, helptools writes only a reference
page with the commands, settings and functions, and links it to the author's page.

## Turn it on

Add `helptools` to your setup. It needs Neovim 0.12 or newer.

```lua
require("pantry").setup({ helptools = {} })
```

Turning it on adds one autocommand and nothing else at startup. When `vim.pack` installs or updates
a plugin, helptools builds that plugin's page.

## Read a page

Each plugin's page opens with `:help`:

| Page                     | Written when                      | Opens with                     |
| ------------------------ | --------------------------------- | ------------------------------ |
| `<plugin>.txt`           | The plugin has no help of its own | `:help <plugin>.txt`           |
| `<plugin>-reference.txt` | The plugin ships `doc/*.txt`      | `:help <plugin>-reference.txt` |

Each section has a tag: `<plugin>-commands`, `<plugin>-settings` and `<plugin>-functions`, so
`:help oil.nvim-settings` goes straight to oil's settings. On a page made from a README, each
heading becomes a tag too: a `Quick start` heading is `:help <plugin>-quick-start`. When the README
already has a `Commands` or `Settings` heading, the generated section's tag ends in `-list`.

## Where pages go

Pages go into `doc/` under `stdpath("data")/helptools`, which helptools adds to the runtimepath. It
runs `:helptags` there after each page. It never writes into a plugin's own folder.

## What a page shows

- **Commands**: read from Neovim for a plugin that is loaded, and from its source for one that is
  not. A command whose name the source builds while the plugin runs is left out.
- **Settings**: each default as `path = value`, grouped under its parent with the values aligned and
  coloured by type. Every line keeps the full path, so `/float.padding` finds it. helptools reads defaults only for the plugins it
  knows how to read: oil.nvim, overseer.nvim, conform.nvim, gitsigns.nvim and blink.cmp. Any other
  plugin gets no Settings section. A setting whose name starts with `_` is left out.
- **Functions**: each public function of the plugin's main module with the parameters its source
  names, and the first line of the `---` comment above it indented under it. A function found only
  while the plugin runs shows `name(…)`.

## Functions

| Function         | What it does                                                                     |
| ---------------- | -------------------------------------------------------------------------------- |
| `setup()`        | Builds a plugin's page each time `vim.pack` installs or updates it.              |
| `sidebar()`      | Opens the sidebar beside the help page in the current window.                    |
| `build(name)`    | Builds the page of the plugin named `name` on the runtimepath. Returns its path. |
| `build_all()`    | Builds the page of every plugin on the runtimepath. Returns their paths.         |

`build_all()` skips folders under `$VIMRUNTIME`, folders with neither a `lua/` nor a `plugin/`
folder, and the repository Neovim was opened in.

## The sidebar

`sidebar()` opens a pane to the right of a help page. It lists your pins, then the page's outline:
its headings, and inside the one you are in, settings grouped by their parent. A bar marks where the
page's cursor is, and it moves as you read. Under the outline the pane says what the cursor is on and
which keys act on it. Move between the page and the pane with Vim's own window keys.

| Key in the pane | What it does                                                               |
| --------------- | -------------------------------------------------------------------------- |
| `enter`         | Goes to the heading or group on the row; `ctrl-o` comes back. On a pin, opens it with `:help`. |
| `p` / `x`       | Pins the section the page's cursor is in, or unpins the pin on the row.    |
| `y`             | Copies what the page's cursor is on; a setting is copied as `path = value`. |
| `gc`            | Opens your config in a new tab where it sets that setting.                 |
| `gx` `gi` `gp`  | Opens the plugin on GitHub, its issues or its pull requests. Issues and pull requests open in Snacks' GitHub pickers when Snacks is loaded. |
| `g?`            | Shows every key, or the short list again.                                  |
| `q`             | Closes the pane.                                                           |

While the pane is open, `K` on a `|link|` in the page peeks at the text it leads to; `K` again
enters the peek, `enter` opens the link and `ctrl-t` comes back. Anywhere else `K` does what it did
before, and the page gets its own `K` back when the pane closes.

The sidebar adds no command or key unless you ask:

```lua
require("pantry").setup({ helptools = { sidebar = { command = true, key = "<leader>hs" } } })
```

`command` adds `:HelptoolsSidebar`. `key` is skipped when you already map that key.

The sidebar is a pinned sidebar on Neovim 0.13 or newer.
`<C-w>o` leaves the sidebar open. `q` closes it.
To have `<C-w>o` close it too, turn the pinned sidebar off:

```lua
require("pantry").setup({ helptools = { sidebar = { pinned = false } } })
```

On Neovim 0.12 `pinned` is accepted and does nothing.
