# focus

The focus jar dims every line outside the code around the cursor. While focus is on, two keys show
more or less of the code.

For example, in a JSON file you can light only the current `key: value` line, then the object around
it, then the whole file.

## Turn it on

Add `focus` to your setup. It needs Neovim 0.12 or newer.

```lua
require("pantry").setup({ focus = {} })
```

With `focus = {}`, the jar is set up and off until you turn it on. `:checkhealth pantry` reports it
as set up and off.

The focus jar has no key to turn it on. Map `toggle()` to a key of your own:

```lua
vim.keymap.set("n", "<leader>uf", require("pantry.focus").toggle)
```

## Keys

The keys work in normal mode. They exist only while focus is on, and only in the buffers you visit
while it is on. Turning focus off removes them.

| Key     | Action                    |
| ------- | ------------------------- |
| `<M-o>` | Show more: one level out. |
| `<M-i>` | Show less: one level in.  |

## What it lights

The focus jar reads the structure of the buffer from Neovim's built-in tree-sitter. Each level
lights one tree-sitter node and dims the rest:

- Level 0 is the line under the cursor, such as a statement in Lua or a `key: value` pair in JSON.
- Each level up lights the next node that covers more lines. A node that covers the same lines as
  the one below it is skipped, so every key press changes what you see.
- The last level is the whole buffer.

When you turn focus on, it lights the first block around the cursor that spans more than one line.
The level stays the same when you move the cursor, and the lit lines follow the cursor.

A buffer with no tree-sitter parser has two levels:

- Level 0 lights the paragraph under the cursor. Blank lines separate paragraphs.
- Level 1 lights the whole buffer.

## What it never dims

The focus jar never dims these:

- Floating windows.
- Buffers that have a `buftype`, such as help and terminal buffers.

## Colors

`PantryFocusDim` colors the dimmed lines. It links to `Comment`. A colorscheme can set its own color
for it.

## Options

These options set the keys and whether focus is on at startup.

| Option    | Default | Meaning                                    |
| --------- | ------- | ------------------------------------------ |
| `keys`    | `{}`    | Set a key to `false` to leave it unmapped. |
| `enabled` | `false` | Set to `true` to turn focus on at startup. |

`enabled = false` written out leaves the jar out, as it does for every jar. pantry then does not set
it up, and `:checkhealth pantry` does not list it. When an earlier `pantry.setup` set the jar up,
pantry turns it off with `disable()`.

Each setup starts from these defaults. An option you leave out of a later setup goes back to its
default. It does not keep the value from the earlier setup.

This leaves `<M-i>` unmapped:

```lua
require("pantry").setup({
  focus = {
    keys = { ["<M-i>"] = false },
  },
})
```

## Functions

Call these from a mapping or from the command line. `widen()` and `narrow()` do nothing while focus
is off.

| Function       | What it does                                          |
| -------------- | ----------------------------------------------------- |
| `enable()`     | Turns focus on.                                       |
| `disable()`    | Turns focus off and lights every line.                |
| `toggle()`     | Turns focus on when it is off, and off when it is on. |
| `widen()`      | Lights one level more.                                |
| `narrow()`     | Lights one level less.                                |
| `is_enabled()` | Says whether focus is on.                             |
| `lit(win)`     | Gives the lit lines of a window.                      |

Each function lives on the focus module. For example, turn focus on:

```lua
require("pantry.focus").enable()
```

## For other plugins

`lit(win)` gives the first and last line of the lit lines in a window, such as
`{ first = 4, last = 12 }`. Use `0` for the current window. It gives `nil` while focus is off.

The focus jar sends the `User` event `PantryFocus` when the lit lines change, and when focus turns on
or off:

```lua
vim.api.nvim_create_autocmd("User", {
  pattern = "PantryFocus",
  callback = function()
    print(vim.inspect(require("pantry.focus").lit(0)))
  end,
})
```
