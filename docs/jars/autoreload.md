# autoreload

The autoreload jar reloads a buffer when another program changes its file. It works while Neovim
sits idle, so you see the new text without touching a key. It then shows you which lines changed.

## Turn it on

Add `autoreload` to your setup. It needs Neovim 0.12 or newer.

```lua
require("pantry").setup({ autoreload = {} })
```

The jar follows every file buffer from then on, and the ones that are already open.

## What it follows

The jar reloads a buffer after each of these:

- A program writes to the file.
- A program replaces the file with a new one of the same name. Many editors and formatters save this
  way.
- The file is deleted and created again.
- The file did not exist when you opened the buffer, and a program creates it.

A buffer stops being followed when you delete or wipe it. A buffer you rename or save under a new
name, as with `:saveas`, is followed at its new path.

When a file that did not exist appears under unsaved changes, Neovim warns that it was created after
editing started. The jar keeps your text.

## What it shows after a reload

The lines that are new or changed are highlighted for a moment. A new reload of the same buffer
replaces its earlier highlight. A notice names each file and how
many of its lines changed:

```text
reloaded a.txt (6 lines), b.txt (2 lines)
```

Files that reload within 50 milliseconds of the first one share one notice, as after a branch
switch. The notice stays on one line. When the names do not fit, it ends with a count, such as
`and 3 more`. When no name fits, it says only how many files reloaded, such as `reloaded 4 files`.

Removed lines are counted, but there is nothing left of them to highlight. A file whose reload
changed no line is left out of the notice.

The jar does this for every reload: its own, Neovim's, and one you ask for with `:checktime` or
`:edit`.

The highlight uses the group `PantryAutoreloadChange`, which links to `DiffChange`, or to `DiffAdd`
when `DiffChange` has no background in your terminal's colors. It shows over the highlights of other
plugins. Give it a look of your own:

```lua
vim.api.nvim_set_hl(0, "PantryAutoreloadChange", { link = "Visual" })
```

To compare, the jar keeps a copy of the lines of each file buffer. With `flash` and `notify`
both off, it keeps none.

## What it leaves alone

- A buffer with unsaved changes. Neovim asks what to do, as it does after `:checktime`. The jar
  never replaces your text on its own.
- A buffer with no name, and a buffer with a `buftype`, such as a help or terminal buffer.
- A buffer whose file is gone from disk. It keeps its text until the file comes back, and Neovim's
  `E211` error does not show, not even after `:checktime`.

The jar reloads without a question only when `autoread` is on. It is on by default.
When it is off, Neovim asks before loading a file that appears. If a `FileChangedShell` handler
chooses how to reload a changed file, the jar leaves that choice alone.

## On a Neovim that reloads by itself

Newer versions of Neovim watch each file themselves and reload it when `autoread` is on. The jar
sees this and leaves a write to the file, and a file replaced by a new one, to Neovim. It still adds
these:

- A file that is deleted and created again is reloaded. Neovim alone stops following a file once it
  is gone, and keeps the old text when the file comes back.
- A file that did not exist when you opened the buffer is loaded when a program creates it.
- A deleted file raises no `E211` error.
- The highlight and the notice after a reload.

The jar knows that Neovim watches files when Neovim's `nvim.autoread` autocmd group exists. For a
buffer with `autoread` off, Neovim does not watch, and the jar does all of the work itself.

## With autosave

The two jars work together. [autosave](autosave.md) does not save over a change that someone else
made on disk. Once autoreload has loaded that change, your next edit saves as usual.

## Options

| Option    | Default              | Meaning                                                                                     |
| --------- | -------------------- | ------------------------------------------------------------------------------------------- |
| `flash`   | `{ timeout = 1500 }` | `timeout` is how many milliseconds the changed lines stay highlighted. `false` turns it off |
| `notify`  | `true`               | Set to `false` to turn the notice off                                                       |
| `enabled` | `true`               | Set to `false` to leave the jar out                                                         |

This keeps the highlight for half a second and shows no notice:

```lua
require("pantry").setup({
  autoreload = {
    flash = { timeout = 500 },
    notify = false,
  },
})
```

`enabled = false` leaves the jar out, as it does for every jar. pantry then does not set it up, and
`:checkhealth pantry` does not list it.

Setting the jar up again replaces the earlier setup, so changed options take full effect. An option
of the wrong type stops setup with an error that names it, such as `pantry.autoreload.flash`.
A misspelled option stops setup the same way, such as `pantry.autoreload.notfy`.

## Functions

| Function       | What it does                                                                                                                               |
| -------------- | ------------------------------------------------------------------------------------------------------------------------------------------ |
| `disable()`    | Stops following files and stops the highlight and notice. It removes the `PantryAutoreloadChange` link, unless you set the group yourself. |
| `is_enabled()` | Says whether the jar is set up and not disabled.                                                                                           |
