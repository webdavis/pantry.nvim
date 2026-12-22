local t = require("test.testutil")
local Helpers = require("tests.helpers")
local ansible = require("tests.helpers.ansible")
local n = Helpers.n
local eq = t.eq

local PLAY = { "- hosts: all" }

local panes = function()
  return n.exec_lua([[
    local found = {}
    for _, win in ipairs(vim.api.nvim_list_wins()) do
      local config = vim.api.nvim_win_get_config(win)
      if config.relative ~= "" and config.focusable then
        local buf = vim.api.nvim_win_get_buf(win)
        local name = vim.bo[buf].filetype == "pantry-ansible-runs" and "list" or "output"
        found[name] = {
          hidden = config.hide,
          current = win == vim.api.nvim_get_current_win(),
          lines = vim.tbl_filter(function(line)
            return line ~= ""
          end, vim.api.nvim_buf_get_lines(buf, 0, -1, false)),
        }
      end
    end
    return found
  ]])
end

local two_runs = function()
  local root = ansible.project({ ["a.yml"] = PLAY, ["b.yml"] = PLAY })
  ansible.setup({ command = { "sh", "-c", "echo output of ${0##*/}; sleep 30" } })
  n.command("edit " .. root .. "/a.yml")
  n.command("Ansible run")
  n.command("edit " .. root .. "/b.yml")
  n.command("Ansible run")
  ansible.wait_for([[return #vim.tbl_filter(function(buf)
    return (vim.api.nvim_buf_get_lines(buf, 0, 1, false)[1] or ""):find("^output of") ~= nil
  end, vim.api.nvim_list_bufs()) == 2]])
end

t.describe("ansible list of runs", function()
  Helpers.new_child()

  t.it("the list shows both runs, newest first, and j shows the other run's output", function()
    two_runs()
    n.command("Ansible runs")
    local before = panes()

    Helpers.type_keys("j")

    local after = panes()
    eq(
      {
        " Runs               1/2 ",
        " › #2 b.yml",
        "   starting       00:00 ",
        "   #1 a.yml",
        "   starting       00:00 ",
      },
      vim.tbl_map(function(line)
        return (line:gsub("%d%d:%d%d", "00:00"))
      end, before.list.lines)
    )
    eq({ true, "output of b.yml" }, { before.list.current, before.output.lines[1] })
    eq("output of a.yml", after.output.lines[1])
  end)

  t.it("in a narrow editor the list folds into the output's place, and l swaps them", function()
    two_runs()
    n.command("set columns=43 lines=14")
    n.command("Ansible runs")
    local on_list = panes()

    Helpers.type_keys("l")

    local on_output = panes()
    eq({ false, true, true }, { on_list.list.hidden, on_list.output.hidden, on_list.list.current })
    eq({ true, false, true }, { on_output.list.hidden, on_output.output.hidden, on_output.output.current })
  end)

  t.it("r on a finished run starts it again as a new run", function()
    local root = ansible.project({ ["a.yml"] = PLAY })
    ansible.setup({ command = { "true" } })
    n.command("edit " .. root .. "/a.yml")
    n.command("Ansible run")
    ansible.wait_notice("ansible #1 a.yml done")
    n.command("Ansible runs")

    Helpers.type_keys("r")

    t.matches("^ › #2 a%.yml", panes().list.lines[2])
  end)
end)
