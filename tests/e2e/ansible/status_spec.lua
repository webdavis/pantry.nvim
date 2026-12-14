local t = require("test.testutil")
local Helpers = require("tests.helpers")
local ansible = require("tests.helpers.ansible")
local n = Helpers.n
local eq = t.eq

local statusline = function()
  return n.exec_lua("return vim.api.nvim_eval_statusline(vim.o.statusline, {}).str")
end

t.describe("ansible status", function()
  Helpers.new_child()

  t.it("a statusline that places status() shows the run's task, then how it ended", function()
    ansible.needs_ansible()
    local root = ansible.project({
      ["site.yml"] = ansible.playbook({ "- name: Wait", "  command: sleep 2" }),
    })
    ansible.setup()
    n.command([[set statusline=%{%v:lua.require'pantry.ansible'.status()%}]])
    n.command("edit " .. root .. "/site.yml")

    n.command("Ansible run")

    ansible.wait_for([[return vim.api.nvim_eval_statusline(vim.o.statusline, {}).str:find("1/1 Wait") ~= nil]])
    ansible.wait_notice("ansible #1 site.yml done")
    t.matches("^ansible #1 site%.yml  done  1 ok  00:0%d$", statusline())
  end)

  t.it("without a run the segment is empty", function()
    ansible.setup()

    eq("", n.exec_lua("return require('pantry.ansible').status()"))
  end)
end)
