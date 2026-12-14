local t = require("test.testutil")
local Helpers = require("tests.helpers")
local v = require("tests.helpers.ansible_vault")
local n = Helpers.n
local eq = t.eq

local on_encrypt = function(shell)
  return ('case "$1" in encrypt) %s;; esac'):format(shell)
end

local open_changed = function(before)
  local root = v.project({ ["vault.yml"] = v.VAULTS.default }, { before = before })
  v.setup()
  n.command("set columns=160")
  n.command("edit " .. root .. "/vault.yml")
  n.command("normal! Goextra: MARKER-typed-12")
  return root
end

local state = function(root)
  return { vim.fn.readfile(root .. "/vault.yml"), n.api.nvim_get_option_value("modified", { buf = 0 }) }
end

t.describe("ansible vault failures", function()
  Helpers.new_child()

  t.it("an ansible-vault killed while it encrypts leaves the file as it was and the buffer changed", function()
    v.needs_ansible()
    local root = open_changed(on_encrypt("kill -9 $$"))

    n.command("write")

    eq({ v.VAULTS.default, true }, state(root))
  end)

  t.it("a failed encrypt leaves the file as it was and the buffer changed, and says why in one line", function()
    v.needs_ansible()
    local root = open_changed(on_encrypt('echo "[ERROR]: scratch failure" >&2; exit 1'))

    n.command("write")

    eq({
      { v.VAULTS.default, true },
      { "ansible: vault.yml is not saved, the file is unchanged: ansible-vault said scratch failure" },
    }, { state(root), v.notices() })
  end)

  t.it("an encrypt that gives no vault text leaves the file as it was", function()
    v.needs_ansible()
    local root = open_changed(on_encrypt("exit 0"))

    n.command("write")

    eq({ v.VAULTS.default, true }, state(root))
  end)

  t.it("an encrypt stopped with Ctrl-C leaves the file as it was and the buffer changed", function()
    v.needs_ansible()
    local root = open_changed(on_encrypt('touch "$(dirname "$0")/started"; exec sleep 30'))
    n.api.nvim_input(":write<CR>")
    vim.wait(30000, function()
      return vim.uv.fs_stat(root .. "/.venv/bin/started") ~= nil
    end, 50)

    n.api.nvim_input("<C-c>")

    v.wait_notice("is not saved")
    eq({ v.VAULTS.default, true }, state(root))
  end)
end)
