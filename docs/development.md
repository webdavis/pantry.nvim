# Developing pantry

## Requirements

- [Neovim](https://neovim.io) 0.12 or newer
- [just](https://github.com/casey/just)
- [stylua](https://github.com/JohnnyMorganz/StyLua)
- The [tree-sitter CLI](https://github.com/tree-sitter/tree-sitter/blob/master/crates/cli/README.md)
- A C compiler

## Run the tests

The tests run under [Neovim's own test harness](https://neovim.io/doc/user/dev_test.html). There
are two kinds.

| Kind       | Folder              | Command      | Use it                                   |
| ---------- | ------------------- | ------------ | ---------------------------------------- |
| Isolated   | `tests/unit/<jar>/` | `just test`  | While you write code. It takes a moment. |
| End-to-end | `tests/e2e/<jar>/`  | `just e2e`   | While you write an end-to-end test.      |
| Both       |                     | `just check` | Before you open a pull request.          |
| Trial      |                     | `just try`   | To use a jar by hand.                    |

`just t` is short for `just test`.

Name one or more jars to run only their tests. Name a file to run only that file:

```bash
just t focus
just t focus jumps
just e2e tests/e2e/rsi/insert_spec.lua
```

An isolated test calls the code directly. All isolated tests run in one Neovim process.
A test file must remove the buffers, windows, autocommands, user commands, keymaps and `g:` variables
it adds. If it leaves one behind, the file fails and names what is left.

An end-to-end test gets a fresh child Neovim. Each end-to-end file runs in its own process, all at
once. Shared helpers for them are in `tests/helpers.lua`; require it as `tests.helpers`. Each run
keeps its output, Neovim log and data directory in `deps/runs/e2e/<jar>/<file>/`.

The test files run in a random order, so a test cannot depend on the tests before it. Each run
prints its seed. Set `TEST_SEED` to that seed to run the isolated tests in the same order again. The
end-to-end files run at the same time, so for them the seed repeats only the order in which they
start:

```bash
TEST_SEED=1234 just t
```

The first run sets up `deps/`:

- It downloads the harness files from Neovim at the commit pinned in the `justfile`.
  `just bump-harness` moves that pin to the newest commit on Neovim's master branch.
- It clones nvim-treesitter and nvim-treesitter-textobjects.
- It builds the tree-sitter parsers the tests use. This is what needs the tree-sitter CLI and the C
  compiler.

The tests use their own Neovim data directories under `deps/`, so they never touch your own
parsers and plugins.

## Try a jar

`just try foyer search` opens Neovim without your config, with those jars set up from their
defaults. Name no jar to set up every jar. Put files after `--`: `just try search -- file.lua`.
Neovim opens in the folder you ran `just` from. Its data, state, config and cache go to
`deps/xdg`, so your own Neovim folders stay as they are. The leader key is a space. To try your
own options, such as clipboard's keys, set `TRY_OPTS` to a Lua file that returns the table for
`pantry.setup`: `TRY_OPTS=opts.lua just try clipboard`.

## Measure the coverage

Show which part of each jar's code the tests run:

```bash
just cover
```

It runs the isolated and the end-to-end tests with [LuaCov](https://github.com/lunarmodules/luacov)
and prints the line coverage of each jar and of all of pantry. The row `pantry` is the shared code
directly in `lua/pantry/`. The first run downloads LuaCov into `deps/`. An end-to-end file that runs
for more than three minutes stops, its name is printed, and the other files go on. Each run puts the
test output and the lines that no test runs in `deps/runs/coverage/`. `just check` does not measure
the coverage, so it does not get slower.

## Test against the newest plugins

The `justfile` pins each test plugin to one commit, so a plugin update cannot break the tests by
surprise. Run the tests against the newest commit of each plugin:

```bash
LATEST_PLUGINS=1 just e2e
```

GitHub runs this once a week, with the newest tree-sitter CLI. When it fails, fix pantry, then move
the pins in the `justfile` to the new commits.

## Format the code

Format the Lua files:

```bash
just format
```

## Write a jar

A jar is the module `pantry.<name>` in `lua/pantry/<name>/`. `pantry.setup` loads any name that
resolves. Every jar keeps this contract:

- `setup(opts)` checks every option with `vim.validate` before it changes anything. The error names
  the whole option path, such as `pantry.autosave.mode`. It checks types, the allowed values of a
  choice, number ranges, callbacks and the shape of tables.
- `setup(opts)` replaces. Each call builds the jar's options from its defaults. It removes
  everything the previous setup added. Then it adds the new set. Two calls with the same options
  leave one copy of each autocmd, mapping, user command, timer, file watcher, provider and queue.
- `disable()` removes everything setup added. It removes only what the jar added. It never removes a
  mapping that the user made. Map keys with `pantry.keys`. Its `unmap()` gives each key back the
  mapping it had before `map()`, in each mode and buffer. A key that the user changed while the jar
  was on stays as the user left it. All jars share one record of the mappings they replaced. So
  when two jars map the same key, the user's mapping comes back after both turn off, in either order.
- `is_enabled()` returns whether the jar is on right now. `:checkhealth pantry` reports it. For a
  jar without it, `:checkhealth pantry` says "state unknown".

Before it loads any jar, `pantry.setup` checks that its argument and each jar's value are tables.
It also checks that `enabled` is a boolean. It calls `setup(opts)` for each jar it names, unless the
jar's table has `enabled = false`. When `enabled = false` is for a jar that an earlier call set up,
it calls that jar's `disable()` and drops the jar from `pantry.enabled`. A jar without `disable()`
is only dropped from `pantry.enabled`. A jar that the call does not name stays as it is.

`pantry.setup` sets up the `messages` jar first, so it records what the other jars print. It sets up
the other jars in alphabetical order by name.

`pantry.setup` sets up each jar on its own. When the setup of one jar fails, it still sets up the
other jars. Then it raises one error. The error names each jar that failed and gives its message.
`pantry.setup` turns each jar that failed off with its `disable()`, so nothing that the failed setup
added stays. A jar that failed is not in `pantry.enabled`. When a jar's `disable()` fails,
`pantry.setup` drops the jar from `pantry.enabled`, still sets up the other jars, and names the jar in
the error.

[ADR 1](adr/0001-each-jar-owns-its-lifecycle.md) says why each jar runs this contract on its own.

### Keep the decisions pure

Put the decisions of a jar in its `core/` folder: rules, ordering, wording and layout. A file in
`core/` uses only the values that it gets. It does not read the editor, the disk, git or the clock,
and it changes nothing. The other files of the jar are its shell. The shell reads the editor and
the system, gives the values to `core/`, and applies the result. A jar can also keep pure wording
and layout in a `present/` folder.

`just check` runs `scripts/pure_core.lua`. The script reads every file in a `core/` or `present/`
folder of every jar. It fails when one of them calls the editor or the system, such as `vim.api`,
`vim.fn`, `vim.uv`, `vim.cmd`, `vim.opt`, `vim.treesitter`, `vim.lsp`, `vim.schedule`, `io` or
`os`. The script has the full list. Run it alone with `nvim --clean -l scripts/pure_core.lua`.

## Pull requests

Every pull request runs `just check` on GitHub. It must pass before the pull request can merge.
