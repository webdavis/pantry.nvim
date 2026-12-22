local t = require("test.testutil")
local Helpers = require("tests.helpers")
local ansible = require("tests.helpers.ansible")
local n = Helpers.n
local eq = t.eq

local restart = function(root, command)
  local state = n.exec_lua("return vim.env.XDG_STATE_HOME")
  n.expect_exit(n.command, "qall!")
  n.clear({ args = { "-u", "scripts/minimal_init.lua" } })
  n.exec_lua(
    "local state, command = ...; vim.env.XDG_STATE_HOME = state; require('pantry').setup({ yamlect = {}, ansible = { command = command } })",
    state,
    command
  )
  n.command("edit " .. root .. "/site.yml")
end

local list_and_output = function()
  n.command("Ansible runs")
  return n.exec_lua([[
    local lines = {}
    for _, win in ipairs(vim.api.nvim_list_wins()) do
      local config = vim.api.nvim_win_get_config(win)
      if config.relative ~= "" and config.focusable then
        vim.list_extend(lines, vim.tbl_filter(function(line)
          return line ~= ""
        end, vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(win), 0, -1, false)))
      end
    end
    lines = vim.tbl_map(function(line) return (line:gsub("%d%d:%d%d", "00:00")) end, lines)
    table.sort(lines)
    return lines
  ]])
end

t.describe("ansible saved runs", function()
  Helpers.new_child()

  t.it("the list of runs comes back after a restart, without the output", function()
    local root = ansible.project({ ["site.yml"] = { "- hosts: all" } })
    ansible.setup({ command = { "true" } })
    n.command("edit " .. root .. "/site.yml")
    n.command("Ansible dry-run")
    ansible.wait_notice("ansible #1 site.yml dry run done")

    restart(root, { "true" })

    eq({
      " Runs            1 done ",
      "No output is kept for this run.",
      "▌  done           00:00 ",
      "▌#1 site.yml    dry run ",
    }, list_and_output())
  end)

  t.it("run last repeats a run from before the restart", function()
    local root = ansible.project({ ["site.yml"] = { "- hosts: all" } })
    ansible.setup({ command = { "true" } })
    n.command("edit " .. root .. "/site.yml")
    n.command("Ansible dry-run")
    ansible.wait_notice("ansible #1 site.yml dry run done")
    restart(root, { "true" })
    n.exec_lua("_G.notices = {}; vim.notify = function(message) table.insert(_G.notices, { message }) end")

    n.command("Ansible run-last")

    ansible.wait_notice("ansible #2 site.yml dry run done")
  end)

  t.it("a run still going when Neovim quits comes back as stopped", function()
    local root = ansible.project({ ["site.yml"] = { "- hosts: all" } })
    ansible.setup({ command = { "sh", "-c", "sleep 30" } })
    n.command("edit " .. root .. "/site.yml")
    n.command("Ansible run")

    restart(root, { "true" })

    eq("▌  stopped        00:00 ", list_and_output()[3])
  end)
end)
