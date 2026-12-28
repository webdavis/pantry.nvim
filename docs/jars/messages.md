# messages

The messages jar shows every message in Neovim's ui2 message window. It lists every message since
startup on a key you choose, each with the time it arrived, its level and its kind.

## Turn it on

Add `messages` to your setup. It needs Neovim 0.12 or newer.

```lua
require("pantry").setup({ messages = {} })
```

## Keys

The jar has no key of its own. List a key for each action you want in `keys`. The keys work in
normal mode.

```lua
require("pantry").setup({
  messages = {
    keys = {
      ["<leader>nh"] = "history",
      ["<leader>nb"] = "history_buffer",
    },
  },
})
```

| Action           | What it does                                                           |
| ---------------- | ---------------------------------------------------------------------- |
| `history`        | Show the message history, newest first, in the view that `view` names. |
| `history_buffer` | Show the message history in the buffer view.                           |

Map `history()` yourself:

```lua
vim.keymap.set("n", "<leader>nh", function()
  require("pantry.messages").history()
end, { desc = "messages: Show history" })
```

## How it turns on ui2

At setup, the messages jar turns on ui2 with this call:

```lua
require("vim._core.ui2").enable({ msg = { target = "msg" } })
```

ui2 then shows every message, notifications included, in Neovim's message window.

ui2 is private Neovim API. A Neovim release can change it or remove it without notice. The jar
handles that this way:

- When Neovim has no ui2, the jar leaves it alone. The key still works, and the history lists the
  lines of `:messages` with no time and no kind.
- When ui2 has no message handler to read, the jar records nothing and every message still shows.
  The history lists the lines of `:messages`, with no time and no kind.
- When a new handler takes different arguments, the jar skips the history row for each message. The
  message still shows.

## Messages from before setup

The jar cannot record a message that appeared before setup. The history lists those messages below
the recorded ones, as the lines of `:messages` with no time and no kind.

## Levels

Each message in the history has one of three levels:

- `error` for errors.
- `warn` for warnings.
- `info` for every other message.

A message drawn in the `WarningMsg` or `ErrorMsg` highlight counts as a warning or an error. For
example, a `vim.notify` warning has the level `warn`.

## Views

The history opens in the buffer view, or in a function of your own.

The buffer view opens a read-only buffer in a split:

- Each line shows the time, the level, the kind and the message.
- A message with no time shows `--:--:--` in place of the time.
- A message of several lines continues on indented lines.
- A message wider than the window wraps, whatever `wrap` you set.
- Press `q` to close the buffer. When its window is the only one, `q` goes back to the buffer the
  history opened from.
- Showing the history again while it is open refreshes its window.
- When the screen has no room for another window, a notice says so and nothing opens.
- The buffer has the filetype `pantry-messages`, so a `FileType` autocmd can set its options or
  replace `q`.

A function in `view` gets the entries, newest first. Each entry is a table with these fields:

- `added` is the time the message arrived, in seconds. It is `nil` when the message came from
  `:messages`.
- `kind` is the kind of the message.
- `msg` is the text of the message.
- `level` is `"error"`, `"warn"` or `"info"`.

## Options

These options set ui2, the view and the keys.

| Option | Default    | Meaning                                                       |
| ------ | ---------- | ------------------------------------------------------------- |
| `ui2`  | `true`     | `false` skips enabling ui2. A table goes to ui2 as its options. |
| `view` | `"buffer"` | `"buffer"`, or a function that gets the entries.              |
| `keys` | `{}`       | Maps each key you list to an action.                          |

`ui2 = false` turns off ui2 if the jar enabled it in an earlier setup. It leaves ui2 running if it
was already active before setup, and the jar still records messages from it. When ui2 is not active,
the history comes from `:messages`.

A bad option stops setup with an error that names the option, such as `pantry.messages.view`. Setup
changes nothing in that case.

Each setup starts again from the defaults. A key that an earlier setup mapped and this one leaves
out stops working.

This shows the history in a function of your own:

```lua
require("pantry").setup({
  messages = {
    view = function(entries)
      vim.print(entries)
    end,
  },
})
```

## Functions

| Function       | What it does                                                       |
| -------------- | ------------------------------------------------------------------ |
| `history()`    | Shows the message history in the view that `view` names.           |
| `disable()`    | Removes the keys setup mapped and stops recording. Your keys stay. |
| `is_enabled()` | Says whether the jar is set up and not disabled.                   |

`disable()` also turns ui2 off when setup turned it on. A ui2 that was on before setup stays on.
