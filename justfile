set shell := ["bash", "-euo", "pipefail", "-c"]

export XDG_DATA_HOME := justfile_directory() / "deps/xdg"
export XDG_CONFIG_HOME := justfile_directory() / "deps/xdg"
export XDG_STATE_HOME := justfile_directory() / "deps/xdg"

parsers := "bash c c_sharp clojure cmake cpp css dart diff dtd elixir fish git_config go graphql haskell hcl heex html http ini java javascript json just kotlin latex lua make markdown markdown_inline ninja nix nu perl php powershell proto python query r ron ruby rust scala scss sql svelte swift terraform toml tsx typescript typst vim vue xml yaml zig zsh"
treesitter_pin := "19bdfc04f40ed2ccb3340591d125f759b0406875"
parser_stamp := treesitter_pin + " " + parsers
pins := "nvim-treesitter/nvim-treesitter@" + treesitter_pin + " nvim-treesitter/nvim-treesitter-textobjects@5c7b0263797dfd1bd6202f2b219f3b53a80b2187"
latest := env("LATEST_PLUGINS", "")
harness := "7fea6d0e7c2e5929733a5bcc7b478fd8544a873b"
harness_dir := justfile_directory() / "deps/neovim-test" / harness
luacov := "b1f9eae400da976b93edb7f94cf5d05f538a0655"

alias t := test

# Run the isolated tests: of every jar, of the jars you name, or of one file
test *jars: _harness
    @scripts/test unit "{{ harness_dir }}" {{ jars }}

# Run the end-to-end tests the same way. LATEST_PLUGINS=1 uses the newest test plugins
e2e *jars: _plugins _harness
    @scripts/test e2e "{{ harness_dir }}" {{ jars }}

# Run every test, the format check and the pure-core check, as CI does
check: test e2e
    stylua --check lua tests scripts
    nvim --clean -l scripts/pure_core.lua
    just yamlect-types | diff -u lua/pantry/yamlect/types.lua -

# Open Neovim without your config, with the jars you name or every jar. Files go after --
[no-exit-message]
[positional-arguments]
try *jars: _plugins
    #!/usr/bin/env bash
    set -euo pipefail
    unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE
    export XDG_CACHE_HOME="$XDG_DATA_HOME"
    known="$(cd docs/jars && ls -- *.md | sed 's/\.md$//' | paste -sd' ' -)"
    jars=()
    while [ "$#" -gt 0 ] && [ "$1" != -- ]; do
      [ -f "docs/jars/$1.md" ] || { echo "No jar named '$1'. The jars are: $known" >&2; exit 1; }
      jars+=("$1")
      shift
    done
    [ "$#" -eq 0 ] || shift
    export TRY_JARS="${jars[*]:-$known}"
    cd "{{ invocation_directory() }}"
    exec nvim --clean -u "{{ justfile_directory() }}/scripts/try.lua" "$@"

# Report the line coverage of each jar from the isolated and end-to-end tests
cover: _plugins _harness _luacov
    #!/usr/bin/env bash
    set -euo pipefail
    [ ! -e deps/runs/coverage ] || trash deps/runs/coverage
    mkdir -p deps/runs/coverage/stats
    failed=()
    for kind in unit e2e; do
      NVIM_PRG="$PWD/scripts/nvim-cover" TEST_TIME_LIMIT=180 scripts/test "$kind" "{{ harness_dir }}" \
        >"deps/runs/coverage/$kind.log" || failed+=("$kind")
    done
    # Neovim can hang at exit when a child process ends during its teardown. This ends the
    # Neovims that the tests left behind.
    pkill -KILL -f "$PWD/deps/luacov/src" || true
    nvim --clean -l scripts/cover.lua
    for kind in "${failed[@]}"; do
      echo "Some $kind tests failed. Their output is in deps/runs/coverage/$kind.log." >&2
    done
    [ "${#failed[@]}" -eq 0 ]

yamlect-types:
    @nvim --clean -l scripts/yamlect_types.lua

# Format the Lua files
format:
    stylua lua tests scripts

# Pin the test harness to the newest commit on Neovim's master branch
bump-harness:
    #!/usr/bin/env bash
    set -euo pipefail
    rev="$(git ls-remote --exit-code https://github.com/neovim/neovim refs/heads/master | cut -f1)"
    perl -pi -e "s/^harness := \"\K[0-9a-f]+/$rev/" "{{ justfile() }}"
    echo "The harness is pinned to $rev."

[private]
_parsers:
    @[ "$(cat deps/parsers.ok 2>/dev/null)" = "{{ parser_stamp }}" ] || LATEST_PLUGINS= just _plugins

[private]
_harness:
    #!/usr/bin/env bash
    set -euo pipefail
    [ -d "{{ harness_dir }}" ] && exit 0
    curl --parallel --fail --location --silent --show-error --create-dirs \
      --output "{{ harness_dir }}.tmp/test/#1" \
      "https://raw.githubusercontent.com/neovim/neovim/{{ harness }}/test/{assert.lua,client/rpc_stream.lua,client/session.lua,client/uv_stream.lua,functional/preload.lua,functional/testnvim.lua,functional/testnvim/exec_lua.lua,functional/ui/screen.lua,harness.lua,reporter.lua,runner.lua,testutil.lua}"
    mv "{{ harness_dir }}.tmp" "{{ harness_dir }}"

[private]
_luacov:
    #!/usr/bin/env bash
    set -euo pipefail
    unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE
    [ -d deps/luacov ] || git clone --quiet --filter=blob:none https://github.com/lunarmodules/luacov deps/luacov
    git -C deps/luacov checkout --quiet --detach {{ luacov }} 2>/dev/null || {
      git -C deps/luacov fetch --quiet origin
      git -C deps/luacov checkout --quiet --detach {{ luacov }}
    }

[private]
_plugins:
    #!/usr/bin/env bash
    set -euo pipefail
    unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE
    for pin in {{ pins }}; do
      repo="${pin%@*}"
      rev="${pin#*@}"
      dir="deps/${repo#*/}"
      [ -d "$dir" ] || git clone --quiet --filter=blob:none "https://github.com/$repo" "$dir"
      if [ -n "{{ latest }}" ]; then
        git -C "$dir" fetch --quiet origin
        rev=origin/HEAD
      fi
      git -C "$dir" checkout --quiet --detach "$rev" 2>/dev/null || {
        git -C "$dir" fetch --quiet origin
        git -C "$dir" checkout --quiet --detach "$rev"
      }
    done
    built="$(git -C deps/nvim-treesitter rev-parse HEAD)"
    stamp="$built {{ parsers }}"
    if [ "$(cat deps/parsers.ok 2>/dev/null)" != "$stamp" ]; then
      nvim --headless --noplugin -u scripts/minimal_init.lua \
        -c "lua local ts, langs = require('nvim-treesitter'), vim.split('{{ parsers }}', ' '); ts.install(langs):wait(600000); ts.update(langs):wait(600000)" \
        -c qa
      echo "$stamp" > deps/parsers.ok
    fi
