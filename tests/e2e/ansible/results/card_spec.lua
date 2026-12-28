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

local ran = function(command, playbook)
  local root = ansible.project({ ["site.yml"] = playbook or PLAYBOOK })
  ansible.setup({ command = command })
  n.command("edit " .. root .. "/site.yml")
  n.command("Ansible run")
  ansible.wait_notice("ansible #1 site.yml failed")
end

t.describe("ansible result card", function()
  Helpers.new_child()

  t.it("K on a task with results opens a card of its hosts with the first failure selected", function()
    local command = ansible.needs_ansible()
    ran(command)
    n.command("9")

    Helpers.type_keys("K")

    local lines = float_lines()
    eq({ "  #1 site.yml   Break", "  site.yml:9" }, { lines[1], lines[2] })
    t.matches("^> localhost  failed +%ds   The command exited with a non%-zero", lines[4])
  end)

  t.it("Enter shows the host's full message and q goes back to the hosts", function()
    local command = ansible.needs_ansible()
    ran(command)
    n.command("9")
    Helpers.type_keys("K")

    Helpers.type_keys("<CR>")

    eq(
      { "  The command exited with a non-zero return code.", "  first problem" },
      { float_lines()[6], float_lines()[7] }
    )
    Helpers.type_keys("q")
    t.matches("^> localhost", float_lines()[4])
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

  t.it("the card and a host's message are laid out again when the editor changes size", function()
    local command = ansible.needs_ansible()
    ran(command)
    n.command("9")
    local shown = function(keys, columns, resized)
      n.command("set columns=" .. columns)
      Helpers.type_keys(unpack(keys))
      if resized then
        n.command("set columns=" .. resized)
      end
      local seen = { float_lines(), n.api.nvim_win_get_width(0) }
      Helpers.type_keys(unpack(vim.fn["repeat"]({ "q" }, #keys)))
      return seen
    end

    eq(shown({ "K" }, 36), shown({ "K" }, 80, 36))
    eq(shown({ "K", "<CR>" }, 36), shown({ "K", "<CR>" }, 80, 36))
  end)

  t.it("a resize keeps the cursor's line in a host's long message, and Enter opens it at the top", function()
    local command = ansible.needs_ansible()
    ran(command, ansible.playbook({ "- name: Break", "  command: sh -c 'seq 1 60 >&2; exit 3'" }))
    n.command("6")
    Helpers.type_keys("K", "<CR>", "40G")

    n.command("set columns=70")
    eq(40, n.fn.line("."))

    n.command("set columns=36")
    Helpers.type_keys("G")
    local narrow = n.fn.line("$")
    n.command("set columns=80")
    t.ok(n.fn.line("$") < narrow)
    eq(n.fn.line("$"), n.fn.line("."))

    Helpers.type_keys("q", "<CR>")
    eq(1, n.fn.line("."))
  end)
end)
