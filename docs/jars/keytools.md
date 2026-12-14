# keytools

The keytools jar checks your key mappings. `:checkhealth pantry` shows how many problems it finds.

## Turn it on

Add `keytools` to your setup:

```lua
require("pantry").setup({ keytools = {} })
```

At setup the jar notes every global mapping in the modes it checks. It maps no key and adds no
autocmd or command. With `record = true` it also records every mapping set from then on, with the
file and line that set it.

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

## Options

| Option  | Default             | Meaning                                                               |
| ------- | ------------------- | --------------------------------------------------------------------- |
| `modes`  | `{ "n", "x", "o" }` | The modes to check. Each one is `"n"`, `"x"`, `"o"`, `"i"` or `"t"`.    |
| `record` | `false`             | Records every mapping set after setup, for the `clash` check.            |
| `lint`   | `{ "clash" }`       | The checks whose findings make `lint()` fail. Any check named above.     |

A bad option stops setup with an error that names the option, such as `pantry.keytools.modes[2]` or
`pantry.keytools.lint[1]`.
Setup changes nothing in that case.

Each setup starts again from the defaults and notes the mappings again, so `replaced` counts the
changes since the last setup.

## Functions

| Function             | What it does                                                                  |
| -------------------- | ----------------------------------------------------------------------------- |
| `disable()`          | Turns the jar off and stops recording. Your mappings stay as they are.        |
| `is_enabled()`       | Says whether the jar is set up and not disabled.                              |
| `keys(buffer)`       | Lists every mapping, with `owner`: the plugin, `config` or `neovim`.          |
| `findings(buffer)`   | Lists the findings of every check, each with `check`, `mode`, `keys`, `message` and `source` when known. |
| `free(mode, prefix)` | Lists the letters and digits still free after a prefix such as `"<Space>"`.   |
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
