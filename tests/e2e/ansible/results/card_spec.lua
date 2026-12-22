local t = require("test.testutil")
local Helpers = require("tests.helpers")
local ansible = require("tests.helpers.ansible")
local n = Helpers.n
local eq = t.eq

local PLAYBOOK = ansible.playbook({
  "- name: Say hello",
  "  debug:",
  "    msg: hi",
  "- name: Break",
  "  command: sh -c 'echo first problem >&2; exit 3'",
})

local float_lines = function()
  return n.exec_lua([[
    local win = vim.api.nvim_get_current_win()
    if vim.api.nvim_win_get_config(win).relative == "" then
      return false
    end
    return vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(win), 0, -1, false)
  ]])
end

local ran = function(command)
  local root = ansible.project({ ["site.yml"] = PLAYBOOK })
  ansible.setup({ command = command })
  n.command("edit " .. root .. "/site.yml")
  n.command("Ansible run")
  ansible.wait_notice("ansible #1 site.yml failed")
end

t.describe("ansible result card", function()
  Helpers.new_child()

  t.it("K on a task with results opens a framed card of its hosts with the first failure selected", function()
    local command = ansible.needs_ansible()
    ran(command)
    n.command("9")

    Helpers.type_keys("K")

    local lines = float_lines()
    local config = n.api.nvim_win_get_config(0)
    eq(" site.yml:9", lines[1])
    t.matches("^ › localhost  failed +%ds   The command exited with a non%-zero", lines[3])
    eq({ "╭", " #1 site.yml · Break " }, { config.border[1], config.title[1][1] })
    t.matches(
      "j/k host.*q close",
      table.concat(vim.tbl_map(function(chunk)
        return chunk[1]
      end, config.footer))
    )
    eq({ "ansible://card", "pantry-ansible-card", false, 0 }, {
      n.api.nvim_buf_get_name(0),
      n.eval("&filetype"),
      n.eval("&buflisted") == 1,
      n.eval("&winblend"),
    })
  end)

  t.it("Enter shows the host's full message and q goes back to the hosts", function()
    local command = ansible.needs_ansible()
    ran(command)
    n.command("9")
    Helpers.type_keys("K")

    Helpers.type_keys("<CR>")

    eq({ " The command exited with a non-zero return code.", " first problem" }, { float_lines()[5], float_lines()[6] })
    Helpers.type_keys("q")
    t.matches("^ › localhost", float_lines()[3])
  end)

  t.it("q closes the card and gives the cursor back to the file", function()
    local command = ansible.needs_ansible()
    ran(command)
    n.command("9")
    Helpers.type_keys("K")

    Helpers.type_keys("q")

    eq({ false, 9 }, { float_lines(), n.fn.line(".") })
  end)

  t.it("K off a task with results does what K did before", function()
    local root = ansible.project({ ["site.yml"] = PLAYBOOK })
    n.command("edit " .. root .. "/site.yml")
    n.exec_lua([[vim.keymap.set("n", "K", function() _G.hovered = true end, { buffer = 0 })]])
    ansible.setup({ command = { "true" } })

    Helpers.type_keys("K")

    eq(true, n.exec_lua("return _G.hovered"))
  end)
end)
