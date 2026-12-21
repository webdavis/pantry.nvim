local t = require("test.testutil")
local eq = t.eq

local refusing = function()
  local ran = {}
  local system = function(argv)
    ran[#ran + 1] = argv[1]
    return { code = 0, stdout = "" }
  end
  local lock = require("pantry.ansible.vault.lock").new({
    allow = function()
      return false
    end,
    secrets = {
      source = function()
        return {}
      end,
    },
    system = system,
    program = function()
      return { "ansible-vault" }
    end,
    script = "/script",
    identities = function()
      return { "default" }
    end,
  })
  return lock, ran, system
end

t.describe("ansible vault in a project the user did not approve", function()
  t.it("a seal runs no ansible-vault and names the refusal", function()
    local lock, ran = refusing()

    eq({ { nil, { untrusted = true } }, {} }, { { lock.seal("/lab", "default", {}, "secret\n") }, ran })
  end)

  t.it("the vault diff runs no git before the gate", function()
    local lock, ran, system = refusing()
    local said = {}
    local buf = vim.api.nvim_create_buf(true, false)
    vim.api.nvim_buf_set_name(buf, vim.fn.tempname() .. "/vault.yml")
    local diff = require("pantry.ansible.vault.diff").new({
      lock = lock,
      allow = function()
        return false
      end,
      notify = function(message)
        said[#said + 1] = message
      end,
      root = function()
        return "/lab"
      end,
      vault = function()
        return { root = "/lab", label = "default" }
      end,
      system = system,
    })

    diff.show(buf)
    vim.api.nvim_buf_delete(buf, { force = true })

    eq({ {}, 1 }, { ran, #said })
  end)
end)
