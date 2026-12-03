# pantry.nvim

pantry.nvim is a pantry of small Neovim features, called jars.

Each jar does one job that could have been a plugin of its own. You open the jars you want, and the
rest never load.

## What's in the pantry

| Jar                                   | What it does for you                                                                                                                          |
| ------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------- |
| [rsi](docs/jars/rsi.md)               | Edit in insert mode and on the command line with your shell's readline keys, like `<C-a>` to go to the start and `<M-f>` to go forward a word |
| [linelimit](docs/jars/linelimit.md)   | See a line getting too long: a faint mark near the limit, and `+N` once it is past                                                            |
| [jumps](docs/jars/jumps.md)           | Go to the next or previous function, block, diagnostic, merge conflict, or file in the same folder                                            |
| [focus](docs/jars/focus.md)           | Dim everything except the code around the cursor, and show more or less of it with a key                                                      |
| [markdown](docs/jars/markdown.md)     | Check off a task with one key, and move between checkboxes and code blocks                                                                    |
| [messages](docs/jars/messages.md)     | See every message again on a key you choose, with its time and level. It also turns on Neovim's experimental message window                   |
| [autosave](docs/jars/autosave.md)     | Save a file for you when you stop working on it, and never over a change that someone else made on disk                                       |
| [savetools](docs/jars/savetools.md)   | Make the missing folder, make a new script executable, catch a slip such as `:w]`, and save through sudo                                      |
| [parsers](docs/jars/parsers.md)       | Turn tree-sitter on for each file you open, and install the parser when it is missing                                                         |
| [autoreload](docs/jars/autoreload.md) | Reload a file when another program changes it, show which lines changed, and never touch your unsaved changes                                 |
| Jar                                 | What it does for you                                                                                                                        |
| ----------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------- |
| [foyer](docs/jars/foyer.md)         | Start in a screen of your work in progress, your next tasks from a file or a task program, and the files you opened last, each one key away |
| [clipboard](docs/jars/clipboard.md) | Copy the line, the file's path, a GitHub link, a diagnostic and more to the system clipboard, each on a key you choose                      |

Each jar's page lists its keys and options.

## Setup

### Requirements

- [Neovim](https://neovim.io) 0.12 or newer

### Install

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
    foyer = {},
    parsers = {},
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
  foyer = {},
  parsers = {},
})
```

### Map a key for focus

focus stays off until you turn it on, and it has no key of its own. Map one:

```lua
vim.keymap.set("n", "<leader>uf", function()
  require("pantry.focus").toggle()
end)
```

### Map keys for clipboard

clipboard maps no key of its own. This lazy.nvim spec gives every copy and the operator a key. The
keys are suggestions. Paste the spec, then change or remove any line:

```lua
{
  "webdavis/pantry.nvim",
  dependencies = { "nvim-treesitter/nvim-treesitter" },
  opts = {
    -- Add your other jars here, such as rsi = {}.
    clipboard = {
      keys = {
        Y = "line_end",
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
        ["<leader>yr"] = "path",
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
        ["<leader>y"] = "selection",
        ["<leader>Yd"] = "dedented",
        ["<leader>YL"] = "path_lines",
        ["<leader>Yg"] = "github_lines",
        ["<leader>Y`"] = "code_block",
      },
    },
  },
  config = function(_, opts)
    require("pantry").setup(opts)
    local clipboard = require("pantry.clipboard")
    vim.keymap.set("n", "<leader>y", clipboard.operator, { expr = true, desc = "Copy a motion" })
    vim.keymap.set("x", "Y", function()
      clipboard.copy("selected_lines")
    end, { desc = "Copy the whole selected lines" })
  end,
}
```

`config` maps the operator and the visual `Y` by hand. The
[clipboard page](docs/jars/clipboard.md#map-the-copies) says why, and what each copy takes.

If you already highlight every yank from a `TextYankPost` autocmd, add
`flash = { operator = false }` beside `keys`, so the operator's text flashes once and not twice.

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
| `[[` to go up to the function or block you are in               | [nvim-treesitter-context](https://github.com/nvim-treesitter/nvim-treesitter-context)                        |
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
