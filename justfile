set shell := ["bash", "-euo", "pipefail", "-c"]

export XDG_DATA_HOME := justfile_directory() / "deps/xdg"
export XDG_CONFIG_HOME := justfile_directory() / "deps/xdg"
export XDG_STATE_HOME := justfile_directory() / "deps/xdg"

parsers := "bash json lua markdown markdown_inline python rust swift toml yaml"
pins := "echasnovski/mini.nvim@f9ac12d7cbd2563cfc2cce9a8152fc8df2ad0d6f nvim-treesitter/nvim-treesitter@19bdfc04f40ed2ccb3340591d125f759b0406875 nvim-treesitter/nvim-treesitter-context@8decd73460d26ef0a0befb745d022dd1fc2c38b8 nvim-treesitter/nvim-treesitter-textobjects@5c7b0263797dfd1bd6202f2b219f3b53a80b2187"
latest := env("LATEST_PLUGINS", "")
harness := "7fea6d0e7c2e5929733a5bcc7b478fd8544a873b"
harness_dir := justfile_directory() / "deps/neovim-test" / harness

# Run the tests, one file per Neovim at once. LATEST_PLUGINS=1 uses the newest test plugins
test: install-test-plugins install-harness
    nvim --headless --noplugin -u scripts/minimal_init.lua -c "lua MiniTest.run()"
    find tests -name '*_spec.lua' | sort | xargs -r -P "$(getconf _NPROCESSORS_ONLN)" -n 1 just _run

# Run one test file
test-file file: install-test-plugins install-harness
    just _run {{ file }}

[private]
_run file:
    #!/usr/bin/env bash
    set -uo pipefail
    unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE
    run="$PWD/deps/runs/$(basename "{{ file }}" .lua)"
    mkdir -p "$run"
    NVIM_LOG_FILE="$run/nvim.log" LUA_PATH="{{ harness_dir }}/?.lua;$PWD/lua/?.lua;$PWD/lua/?/init.lua;;" \
      nvim --clean -l "{{ harness_dir }}/test/runner.lua" -X"$run/xdg" \
      --helper="{{ harness_dir }}/test/functional/preload.lua" "{{ file }}" > "$run/output" 2>&1
    status=$?
    cat "$run/output"
    exit "$status"

# Download Neovim's test harness at the pinned commit
install-harness:
    #!/usr/bin/env bash
    set -euo pipefail
    [ -d "{{ harness_dir }}" ] && exit 0
    curl --parallel --fail --location --silent --show-error --create-dirs \
      --output "{{ harness_dir }}.tmp/test/#1" \
      "https://raw.githubusercontent.com/neovim/neovim/{{ harness }}/test/{assert.lua,client/rpc_stream.lua,client/session.lua,client/uv_stream.lua,functional/preload.lua,functional/testnvim.lua,functional/testnvim/exec_lua.lua,functional/ui/screen.lua,harness.lua,reporter.lua,runner.lua,testutil.lua}"
    mv "{{ harness_dir }}.tmp" "{{ harness_dir }}"

# Clone the pinned test plugins and build the parsers
install-test-plugins:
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
    if [ "$(cat deps/parsers.ok 2>/dev/null)" != "$built" ]; then
      nvim --headless --noplugin -u scripts/minimal_init.lua \
        -c "lua local ts, langs = require('nvim-treesitter'), vim.split('{{ parsers }}', ' '); ts.install(langs):wait(600000); ts.update(langs):wait(600000)" \
        -c qa
      echo "$built" > deps/parsers.ok
    fi

# Format the Lua files with stylua
format:
    stylua lua tests scripts
