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
- **Settings**: each default as `path = value`. helptools reads defaults only for the plugins it
  knows how to read: oil.nvim, overseer.nvim, conform.nvim, gitsigns.nvim and blink.cmp. Any other
  plugin gets no Settings section. A setting whose name starts with `_` is left out.
- **Functions**: each public function of the plugin's main module, with the first line of the
  `---` comment above it.

## Functions

| Function         | What it does                                                                     |
| ---------------- | -------------------------------------------------------------------------------- |
| `setup()`        | Builds a plugin's page each time `vim.pack` installs or updates it.              |
| `build(name)`    | Builds the page of the plugin named `name` on the runtimepath. Returns its path. |
| `build_all()`    | Builds the page of every plugin on the runtimepath. Returns their paths.         |

`build_all()` skips folders under `$VIMRUNTIME`, folders with neither a `lua/` nor a `plugin/`
folder, and the repository Neovim was opened in.
