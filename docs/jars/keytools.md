# keytools

The keytools jar checks your key mappings. `:checkhealth pantry` shows how many problems it finds.

## Turn it on

Add `keytools` to your setup:

```lua
require("pantry").setup({ keytools = {} })
```

At setup the jar notes every global mapping in the modes it checks. It maps no key and adds no
autocmd or command.

## Checks

`:checkhealth pantry` runs these checks over the global mappings and the current buffer's
file-local mappings. A file-local mapping counts in place of a global one with the same keys.

| Check         | What it finds                                                                   |
| ------------- | ------------------------------------------------------------------------------- |
| `wait`        | A mapping that also starts a longer one, such as `<Space>p` beside `<Space>pp`. |
| `undescribed` | A mapping with no description.                                                  |
| `replaced`    | A global key whose mapping changed after setup.                                 |

A `wait` mapping runs only after Neovim waits to see whether a longer one follows. A `replaced` key
usually means a plugin that loaded later took the key over.

The report shows one line per check with the number of findings. A check with findings shows as a
warning.

## Options

| Option  | Default             | Meaning                                                               |
| ------- | ------------------- | --------------------------------------------------------------------- |
| `modes` | `{ "n", "x", "o" }` | The modes to check. Each one is `"n"`, `"x"`, `"o"`, `"i"` or `"t"`. |

A bad option stops setup with an error that names the option, such as `pantry.keytools.modes[2]`.
Setup changes nothing in that case.

Each setup starts again from the defaults and notes the mappings again, so `replaced` counts the
changes since the last setup.

## Functions

| Function       | What it does                                       |
| -------------- | -------------------------------------------------- |
| `disable()`    | Turns the jar off. Your mappings stay as they are. |
| `is_enabled()` | Says whether the jar is set up and not disabled.   |
