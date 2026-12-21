# pantry.nvim

pantry.nvim is a pantry of small Neovim features, called jars.

Each jar does one job that could have been a plugin of its own. You open the jars you want, and the
rest never load.

## What's in the pantry

| Jar                                           | What it does for you                                                                                                                          |
| --------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------- |
| [rsi](docs/jars/rsi.md)                       | Edit in insert mode and on the command line with your shell's readline keys, like `<C-a>` to go to the start and `<M-f>` to go forward a word |
| [linelimit](docs/jars/linelimit.md)           | See a line getting too long: a faint mark near the limit, and `+N` once it is past                                                            |
| [jumps](docs/jars/jumps.md)                   | Go to the next or previous function, block, diagnostic, merge conflict, or file in the same folder                                            |
| [focus](docs/jars/focus.md)                   | Dim everything except the code around the cursor, and show more or less of it with a key                                                      |
| [markdown](docs/jars/markdown.md)             | Check off a task with one key, and move between checkboxes and code blocks                                                                    |
| [messages](docs/jars/messages.md)             | Open the message history with a key you choose. The jar also turns on Neovim's experimental message window                                 |
| [autosave](docs/jars/autosave.md)             | Save a file for you when you stop working on it, and never over a change that someone else made on disk                                       |
| [savetools](docs/jars/savetools.md)           | Make the missing folder, make a new script executable, catch a slip such as `:w]`, and save through sudo                                      |
| [parsers](docs/jars/parsers.md)               | Turn tree-sitter on for each file you open, and install the parser when it is missing                                                         |
| [autoreload](docs/jars/autoreload.md)         | Reload a file when another program changes it, show which lines changed, and never touch your unsaved changes                                 |
| [foyer](docs/jars/foyer.md)                   | Start in a screen of your work in progress, your next tasks from a file or a task program, and the files you opened last, each one key away   |
| [clipboard](docs/jars/clipboard.md)           | Copy the line, the file's path, a GitHub link, a diagnostic and more to the system clipboard, each on a key you choose                        |
| [search](docs/jars/search.md)                 | See the match count at the end of the line. Turn on match numbers and a scrollbar. Lists matches for single-line searches.                    |
| [sticky-context](docs/jars/sticky-context.md) | See the opening lines of scrolled blocks, plus facts such as function coverage and the last test result                                 |
| [yamlect](docs/jars/yamlect.md)               | Name YAML files such as Ansible playbooks and GitHub Actions workflows so linters and language servers can tell them apart                    |
| [keytools](docs/jars/keytools.md)             | Show the keys that can follow a prefix, every key you can press with `g?`, and check your mappings for clashes and missing descriptions        |
| [packtools](docs/jars/packtools.md)           | Install your plugins with Neovim's vim.pack, load each one when it is needed, run build steps, and restore or clean from the command line     |
| [ansible](docs/jars/ansible.md)               | Run playbooks and roles in a real terminal, watch the task and hosts in a run view, and edit vaults decrypted without plain text on disk    |
| [helptools](docs/jars/helptools.md)           | Give every plugin a help page with its README, commands, settings and functions, built when it installs or updates                            |

Each jar's page lists its keys and options.

## Setup

### Requirements

- [Neovim](https://neovim.io) 0.12 or newer

### Install

To try a jar before you install it, clone pantry and run `just try <jar>`. See
[Try a jar](docs/development.md#try-a-jar).

Install pantry with every jar. To leave a jar out, remove its line.

With [lazy.nvim](https://github.com/folke/lazy.nvim):

```lua
{
  "webdavis/pantry.nvim",
  dependencies = { "nvim-treesitter/nvim-treesitter" },
  opts = {
    rsi = {},
    linelimit = {},
    jumps = {},
    focus = {},
    markdown = {},
    messages = {},
    autosave = {},
    autoreload = {},
    savetools = {},
    clipboard = {},
    search = {},
    foyer = {},
    ["sticky-context"] = {},
    parsers = {},
    yamlect = {},
    ansible = {},
  },
}
```

With Neovim's built-in plugin manager:

```lua
vim.pack.add({
  "https://github.com/nvim-treesitter/nvim-treesitter",
  "https://github.com/webdavis/pantry.nvim",
})

require("pantry").setup({
  rsi = {},
  linelimit = {},
  jumps = {},
  focus = {},
  markdown = {},
  messages = {},
  autosave = {},
  autoreload = {},
  savetools = {},
  clipboard = {},
  search = {},
  foyer = {},
  ["sticky-context"] = {},
  parsers = {},
  yamlect = {},
  ansible = {},
})
```

### Map a key for focus

focus stays off until you turn it on, and it has no key of its own. Map one:

```lua
vim.keymap.set("n", "<leader>uf", function()
  require("pantry.focus").toggle()
end)
```

### Name a YAML file

yamlect sets `yaml.ansible` for Ansible files and keeps `yaml` for GitHub Actions workflows.
Use `vim.b.yamlect_type` to run `actionlint` only for `github.workflow`. Run `:Yamlect explain`
to see what named a buffer, or add `# yamlect: <type>` before the file's contents to choose its
type. Share project rules in `.yamlect.lua` and review them before running `:Yamlect trust`.
See [yamlect](docs/jars/yamlect.md) for the types, trust options and commands.

With `yamlls` attached, yamlect also supplies schemas for Kubernetes, OpenAPI and CloudFormation.
Set up yamlect before opening YAML buffers. See [YAML schemas](docs/jars/yamlect.md#yaml-schemas)
to change the defaults.

### Turn off a key or change an option

Some jars map keys that Neovim already uses. jumps takes `{`, `}`, `[[`, `]m` and `]s`, among
others.

To keep Neovim's meaning for a key, set it to `false` in that jar's `keys`:

```lua
require("pantry").setup({
  jumps = {
    keys = { ["[["] = false },
  },
})
```

Every other option goes in the jar's table the same way. Call setup again to set up each jar you
name from its defaults with the new options. To turn a jar off, call setup with `enabled = false`
in its table.

### Plugins and parsers that add more

The [parsers](docs/jars/parsers.md) jar needs nvim-treesitter. The other jars load without the
plugins below.

| To get                                                          | What you need                                                                                                |
| --------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------ |
| jumps and focus in more languages                               | [nvim-treesitter](https://github.com/nvim-treesitter/nvim-treesitter), to install a parser for each language |
| Jumps by function, class, loop, argument and other text objects | [nvim-treesitter-textobjects](https://github.com/nvim-treesitter/nvim-treesitter-textobjects)                |

jumps and focus read your code through tree-sitter parsers. Neovim ships the parsers for Lua,
Markdown, C and Vim script. When you open a file, the parsers jar installs its missing parser if
nvim-treesitter can build it. Without that jar, install a parser by hand:

```vim
:TSInstall python
```

nvim-treesitter builds the parser on your machine. See
[what it requires](https://github.com/nvim-treesitter/nvim-treesitter#requirements).

### Check that it works

List the jars that `pantry.setup` set up, and whether each is on:

```vim
:checkhealth pantry
```

## Learn more

- [Developing pantry](docs/development.md): run the tests and the formatter

The reference for every jar is also inside Neovim:

```vim
:help pantry
```
