# keytools

The keytools jar checks your key mappings. `:checkhealth pantry` shows how many problems it finds.

## Turn it on

Add `keytools` to your setup:

```lua
require("pantry").setup({ keytools = {} })
```

At setup the jar notes every global mapping in the modes it checks, starts keeping the last keys
you type, and, unless `hints = false`, watches the commands you type. Unless `menu = true`, it maps
no key and adds no command. With `record = true` it also records every mapping set from then on,
with the file and line that set it.

## Checks

`:checkhealth pantry` runs these checks over the global mappings and the current buffer's
file-local mappings. A file-local mapping counts in place of a global one with the same keys.

| Check         | What it finds                                                                   |
| ------------- | ------------------------------------------------------------------------------- |
| `wait`        | A mapping that also starts a longer one, such as `<Space>p` beside `<Space>pp`. |
| `undescribed` | A mapping with no description.                                                  |
| `replaced`    | A global key whose mapping changed after setup.                                 |
| `builtin`     | A mapping that takes over one of Neovim's own keys, such as `gg` or `iw`.       |
| `clash`       | A key set from two different places while the jar records.                      |

A `wait` mapping runs only after Neovim waits to see whether a longer one follows. A `replaced` key
usually means a plugin that loaded later took the key over. `builtin` reads Neovim's own keys from
its key index, `:help index`, and names what the key did before. `clash` names both places in the
order they ran; the same line setting a key again is not a clash. It runs only with `record = true`.

The report shows one line per check with the number of findings. A check with findings shows as a
warning.

## Prefix menu

With `menu = true`, keytools reads the keys that follow a prefix itself and lists what can come
next in a small window in the bottom-right corner, one `key  description` per line. A prefix is any
first key that longer mappings or Neovim's own keys start with, in normal, visual and
operator-pending mode: the leader, `g`, `z`, an operator such as `y` or `d`, or `i` and `a` after an
operator or in visual mode.

- The list shows after the leader and after two keys, such as `yi`, once `settle` milliseconds pass
  with no new key, so keys typed a few milliseconds apart show nothing. After one other key, such as
  `g` or `y`, it shows only after `pause` milliseconds, so fast typing shows nothing.
- A key that completes a mapping runs it, with the count and register you typed before it. A key
  that completes one of Neovim's own keys, or that nothing follows, goes on to Neovim as typed.
- When a mapping is also the start of longer ones, `<CR>` runs it. No time limit runs it for you.
- `<Esc>` closes the list and runs nothing. `<BS>` goes back one key, and cancels at the first key.
- Keys that take any character, such as `f`, `t`, `r` and `q`, are never prefixes. The quote, `'`
  and the backtick are, for their lists of live values below.
- While a macro replays, nothing is shown and the keys do what they did when you recorded it.
- Keys and folders appear together in alphabetical order. Set `order = { groups = true }` to show usage sections instead.

keytools keeps a file-local mapping on each prefix key in every file it enters. A file-local
mapping you set on a prefix key itself wins in its file.

### Live values

A row can show what it would act on right now, in a column after its description. keytools works
the values out only when the list shows, and cuts each one to the window.

- After an operator and `i` or `a`, such as `yi`, each text object shows the text it would take.
- After `"` in normal and visual mode, and after `<C-R>` in insert and command-line mode, the list
  holds the registers that hold something, each with its text on one line and line breaks shown as
  `↵`. The clipboard registers `+` and `*` are left out, because reading them runs an outside
  program; typing their name still works.
- After `'` and the backtick, the list holds the set marks, each with its line number and that
  line's text, or the file's name for a mark in another file.
- After `z=` on a misspelled word, the list holds up to nine suggestions, numbered; a number puts
  that suggestion in place of the word. In visual mode the suggestions are for the selected text,
  as Neovim's own `z=` does. On a word spelled right, Neovim's own `z=` runs. A key that is not a
  number closes the list and does nothing.
- A key named in `toggles` shows `on` or `off`, from the function given for it.

The lists of registers, marks and suggestions are headed `REGISTERS`, `MARKS` and `SPELLING`;
a name in `groups` for the same keys replaces it.

Any key that is not in the list goes on to Neovim with the keys before it, so `"xp` and `'x` do
what they do in Neovim even when the register or the mark is empty. Keys typed faster than the
list shows, keys in a replayed macro and keys inside `:normal` work nothing out, so `"ap`, `'a`,
`<C-R>a`, `"a3dd`, `z=` and a dot repeat behave exactly as Neovim's own keys.

### Menus that stay open

A prefix named in `sticky`, such as `<C-W>`, shows its list again after a key under it runs, so
`<C-W>+++` grows a window three times. Its list shows without the pause, and its header shows `↻`
before the group's name. `<Esc>` closes it; a key that is not in the list closes it and goes on to
Neovim.

### Every key

`g?` opens a menu of every key you can press now in normal mode, one row per first key or group,
in three parts: `this file` for keys only the current file has, such as a language server's,
`yours` for your own keys and your plugins', and `neovim` for Neovim's own keys, its default
mappings and the plugins that come with it, such as matchit. A group is in `yours` when one key
under it is yours or a plugin's, and opening it splits its keys into the same parts. Inside a part
the rows fade by use, as in other menus. A group goes one level down, as in any menu, and `<BS>`
comes back up. At the top, `/` filters every key at every level by its keys and description and
shows each hit with its whole sequence, and `<C-D>` and `<C-U>` scroll. `all = false` leaves `g?`
to Neovim, which uses it for rot13.

`<C-N>` and `<C-P>` move a selection through any menu, drawn across the row in `KeytoolsSelected`,
which links to `PmenuSel`. `<CR>` runs the selected row. In the menu of every key, `<C-]>` opens
the file and line that set the selected key, or the help of one of Neovim's own keys. For a
mapping whose line Neovim does not know, keytools takes the line from the recorded sets when
`record = true`, else the first line of the file that writes the key, the leader written as
`<leader>`, else the first line.

### Buffers and windows as rows

A prefix named in `lists` shows the open buffers or the windows of the tab in place of its keys,
such as `{ ["<leader>b"] = "buffers", ["<c-w>l"] = "windows" }`. The first nine rows take the keys
`1` to `9`, later ones the first free letter of their name. A buffer row shows the file's name and
`[+]` when it has changes; choosing it switches to that buffer, and choosing a window row goes to
that window. keytools reads the buffers and windows only when the prefix is typed.

### Labels for keys without a mapping

Some plugins read the keys after their own key, as mini.ai does after `i` and `a`, so `ib` or `iq`
has no mapping and no description. `labels` names such keys by mode, then written keys, then
description:

```lua
labels = {
  xo = { ib = "balanced ( [ {", iq = "quote" },
  n = { ["<leader>z"] = "zen" },
}
```

The modes are `n`, `x` and `o`, and a mode name may join several, such as `xo`, to give them one
table. A labelled key shows in its mode's menu at its place, with its label, and in the `yours`
part of the menu of every key. Choosing it types its keys, through the plugin's own key when one
comes before it. After an operator, a labelled text object shows the text it would take, typed the
same way. A label on a key with a mapping shows only when the mapping has no description of its
own.

## Usage counts

Each time the menu runs a mapping, keytools counts one use of it for the day. It keeps the counts
in memory and adds them to the file `stdpath("state")/pantry/keytools/usage.json` when Neovim exits
and when the jar is disabled. A write adds this session's uses to what is in the file, so two
Neovim sessions keep each other's counts. Days older than `usage.days` are dropped. A missing or
unreadable file counts as no uses.

A key is in one of three groups: `never` when it has no uses in the last `usage.days` days,
`rarely` when it has fewer than `usage.rarely`, and `most` otherwise.
By default, the menu shows use counts on the right. `–` means unused, and a folded range shows
the total for its keys. Keys and descriptions stay at full brightness.

With `order = { groups = true }`, usage sections replace the counts. They appear once you have
used three different choices in that menu and one has reached `most`. Less-used keys then fade
slightly, with `rarely used` and `not used yet` below the most-used keys.

## Key history

keytools keeps the last 200 keys you type, with the mode you typed each one in. `history()` turns
them into what they ran: for each mode, the longest keys that match a mapping or one of Neovim's
own keys. An entry whose keys match nothing has `matched = false`.

## Shorter-way hints

After you type a `:` command that a normal-mode mapping runs, such as `:Git merge` for a mapping to
`<Cmd>Git merge<CR>`, keytools shows one dim line such as `keytools: <Space>gm does this`. The line
stays out of the message history. A mapping in the current file wins, then the one with the fewest
keys. A cancelled command line shows nothing. `hints = false` turns it off.

## Options

| Option  | Default             | Meaning                                                               |
| ------- | ------------------- | --------------------------------------------------------------------- |
| `modes`  | `{ "n", "x", "o" }` | The modes to check. Each one is `"n"`, `"x"`, `"o"`, `"i"` or `"t"`.    |
| `record` | `false`             | Records every mapping set after setup, for the `clash` check.            |
| `lint`   | `{ "clash" }`       | The checks whose findings make `lint()` fail. Any check named above.     |
| `menu`    | `false`             | Reads the keys after a prefix and lists what can follow.                 |
| `all`     | `"g?"`              | The key that opens the menu of every key while `menu` is on; `false` sets no key. |
| `pause`   | `300`               | Milliseconds before the list shows after one key. A whole number from 0 to 5000. |
| `exclude` | `{}`                | Written keys never to treat as a prefix, such as `{ "z", "<C-W>" }`.     |
| `settle`  | `80`                | Milliseconds before a list that shows at once shows, so a quick next key skips it. A whole number from 0 to 1000; `0` shows it at once. |
| `usage`   | `{ days = 30, rarely = 5 }` | `days`: how many days of uses count, from 1 to 365. `rarely`: the uses below which a key is rarely used, from 1 to 1000. `file`: where the counts live. |
| `order`   | `{ groups = false, sort = "alpha" }` | `groups`: show usage sections. `sort`: `"alpha"` by key or `"use"` by uses, most first, inside each section or overall. |
| `hints`   | `true`              | Shows a dim line naming the mapping that does what a typed command did. |
| `groups`  | `{}`                | Names a group by its written prefix, such as `{ ["<leader>g"] = "git" }`. The name heads its menu and labels its row in the menu above. A group without a name shows its key count. |
| `icons`   | `{}`                | Gives a written key or prefix an icon and an optional highlight group, such as `{ ["<leader>gb"] = { "󰊢", "Special" } }`. The keys under a prefix take its icon unless they have their own. The icon sits between key and text and fades with its row. |
| `allow`   | `{}`                | Written keys whose clash is deliberate, such as `{ "<leader>x" }`. The `clash` check and `lint()` leave them out. |
| `toggles` | `{}`                | Marks a written key as a toggle with a function that returns its state, such as `{ ["<leader>uw"] = function() return vim.wo.wrap end }`. Its row shows `on` or `off`. |
| `labels`  | `{}`                | Describes written keys that have no mapping, by mode, such as `{ xo = { ib = "balanced ( [ {" } }`. See [Labels for keys without a mapping](#labels-for-keys-without-a-mapping). |
| `sticky`  | `{}`                | Written prefixes whose list stays open after a key under it runs, such as `{ "<c-w>" }`. |
| `lists`   | `{}`                | Written prefixes that list `"buffers"` or `"windows"` in place of their keys, such as `{ ["<leader>b"] = "buffers" }`. |

A bad option stops setup with an error that names the option, such as `pantry.keytools.modes[2]` or
`pantry.keytools.lint[1]`.
Setup changes nothing in that case.

Each setup starts again from the defaults and notes the mappings again, so `replaced` counts the
changes since the last setup.

## Functions

| Function             | What it does                                                                  |
| -------------------- | ----------------------------------------------------------------------------- |
| `disable()`          | Turns the jar off, stops recording and removes the prefix mappings. Your mappings stay as they are. |
| `is_enabled()`       | Says whether the jar is set up and not disabled.                              |
| `toggle(keys, state)` | Marks a written key as a toggle, as `toggles` does, at any time: before setup, after it, or while the jar is off. For plugins that make their toggles late. |
| `keys(buffer)`       | Lists every mapping, with `owner`: the plugin, `config` or `neovim`.          |
| `findings(buffer)`   | Lists the findings of every check, each with `check`, `mode`, `keys`, `message` and `source` when known. |
| `free(mode, prefix)` | Lists the letters and digits still free after a prefix such as `"<Space>"`.   |
| `usage(buffer)`      | Lists every mapping with `mode`, `keys`, `desc`, `group` and `uses`.          |
| `history()`          | Lists what the typed keys ran, newest first, each with `mode`, `keys`, `desc`, `owner` and `matched`. |
| `hint(command)`      | Names the mapping that runs a command, with `mode`, `keys` and `desc`, or nil. |
| `lint()`             | Prints the findings of the `lint` checks and quits with status 1 if any.      |

The lists are plain tables, ready for a picker. A mapping's owner is the last folder name of the
runtime path entry that holds the file that set it.

## Lint from the command line

`lint()` prints one line per finding of the checks named in `lint`, shaped
`<source>: <check>: <mode> <keys>: <message>`, with `-` for an unknown source. It quits Neovim with
status 1 when it prints anything. Record only when you lint, by reading an environment variable in
your config:

```lua
require("pantry").setup({ keytools = { record = vim.env.KEYTOOLS_RECORD == "1" } })
```

```bash
KEYTOOLS_RECORD=1 nvim --headless "+lua require('pantry.keytools').lint()" +qa
```
