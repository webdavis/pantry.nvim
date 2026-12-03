# Developing pantry

## Requirements

- [Neovim](https://neovim.io) 0.12 or newer
- [just](https://github.com/casey/just)
- [stylua](https://github.com/JohnnyMorganz/StyLua)
- The [tree-sitter CLI](https://github.com/tree-sitter/tree-sitter/blob/master/crates/cli/README.md)
- A C compiler

## Run the tests

Run every test with [Neovim's own test harness](https://neovim.io/doc/user/dev_test.html):

```bash
just test
```

Each file under `tests/e2e/` that ends in `_spec.lua` runs in its own harness, all at once. Each test
gets a fresh child Neovim. A failing file prints its failures and makes `just test` fail. Run one
file on its own:

```bash
just test-file tests/e2e/rsi/insert_spec.lua
```

Shared test helpers live in `tests/helpers.lua`; require it as `tests.helpers`. Each run keeps its
output, Neovim log and data directory in `deps/runs/<jar>/<file>/`.

The first run sets up `deps/`:

- It downloads the harness files from Neovim at the commit pinned in the `justfile`. Move that pin
  by hand.
- It clones nvim-treesitter, nvim-treesitter-context and nvim-treesitter-textobjects.
- It builds the tree-sitter parsers the tests use. This is what needs the tree-sitter CLI and the C
  compiler.

The tests use their own Neovim data directories under `deps/`, so they never touch your own
parsers and plugins.

## Test against the newest plugins

The `justfile` pins each test plugin to one commit, so a plugin update cannot break the tests by
surprise. Run the tests against the newest commit of each plugin:

```bash
LATEST_PLUGINS=1 just test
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
  mapping that the user made.
- `is_enabled()` returns whether the jar is on right now. `:checkhealth pantry` reports it. For a
  jar without it, `:checkhealth pantry` says "state unknown".

Before it loads any jar, `pantry.setup` checks that its argument and each jar's value are tables.
It also checks that `enabled` is a boolean. It calls `setup(opts)` for each jar it names, unless the
jar's table has `enabled = false`. When `enabled = false` is for a jar that an earlier call set up,
it calls that jar's `disable()` and drops the jar from `pantry.enabled`. A jar that the call does
not name stays as it is.

## Pull requests

Every pull request runs the tests and the format check on GitHub. Both must pass before it can
merge.
