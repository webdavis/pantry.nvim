local t = require("test.testutil")
local Helpers = require("tests.helpers")
local ansible = require("tests.helpers.ansible")
local n = Helpers.n
local eq = t.eq

-- The exit at the end keeps sleep a process of its own beside the shell.
local SLOW = { "sh", "-c", "echo 'TASK [Wait] ***'; sleep 30; exit" }

local run_processes = function()
  return n.exec_lua([[
    for _, chan in ipairs(vim.api.nvim_list_chans()) do
      if chan.pty then
        local pids = { vim.fn.jobpid(chan.id) }
        local index = 1
        while pids[index] do
          vim.list_extend(pids, vim.api.nvim_get_proc_children(pids[index]))
          index = index + 1
        end
        return pids
      end
    end
  ]])
end

local start_slow_run = function()
  local root = ansible.project({ ["site.yml"] = { "- hosts: all" } })
  ansible.setup({ keys = { ["<leader>ax"] = "stop" }, command = SLOW })
  n.command("edit " .. root .. "/site.yml")
  n.command("Ansible run")
  ansible.wait_for("return vim.iter(vim.api.nvim_list_bufs()):any(function(buf) " .. [[
    return vim.bo[buf].buftype == "terminal"
      and table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), "\n"):find("TASK %[Wait%]") ~= nil
  end)]])
end

t.describe("ansible stop", function()
  Helpers.new_child()

  t.it("stop asks first, and yes interrupts the run", function()
    start_slow_run()

    n.api.nvim_input("<Bslash>ax")
    n.api.nvim_input("y<CR>")

    ansible.wait_notice("ansible #1 site.yml stopped")
  end)

  t.it("yes for a run that ended while the question was up stops nothing and says it ended", function()
    local gate = vim.fn.tempname()
    local root = ansible.project({ ["site.yml"] = { "- hosts: all" } })
    ansible.setup({
      keys = { ["<leader>ax"] = "stop" },
      command = { "sh", "-c", ("until [ -e %s ]; do sleep 0.05; done"):format(gate) },
    })
    n.command("edit " .. root .. "/site.yml")
    n.command("Ansible run")
    n.api.nvim_input("<Bslash>ax")
    vim.fn.writefile({}, gate)
    ansible.wait_notice("ansible #1 site.yml done")

    n.api.nvim_input("y<CR>")

    ansible.wait_notice("already ended")
    eq({ 2, "ansible: #1 site.yml already ended." }, { #ansible.notices(), ansible.notices()[2] })
  end)

  t.it("no at the question leaves the run going", function()
    start_slow_run()

    n.api.nvim_input("<Bslash>ax")
    n.api.nvim_input("n<CR>")

    eq(true, n.exec_lua("return vim.wait(1000, function() return #_G.notices > 0 end)") == false)
  end)
  t.it("a run that ignores the interrupt is stopped a few seconds later", function()
    local root = ansible.project({ ["site.yml"] = { "- hosts: all" } })
    ansible.setup({ command = { "sh", "-c", "trap '' INT; echo ignoring; sleep 30" } })
    n.command("edit " .. root .. "/site.yml")
    n.command("Ansible run")
    ansible.wait_for([[return vim.iter(vim.api.nvim_list_bufs()):any(function(buf)
      return vim.api.nvim_buf_get_lines(buf, 0, 1, false)[1] == "ignoring"
    end)]])

    n.api.nvim_input(":Ansible stop<CR>y<CR>")

    ansible.wait_notice("ansible #1 site.yml stopped")
  end)

  t.it("quitting Neovim stops every process of a run that is still going", function()
    start_slow_run()
    local pids = run_processes()

    n.expect_exit(n.command, "qall!")

    eq(
      true,
      vim.wait(10000, function()
        return vim.iter(pids):all(function(pid)
          return not vim.uv.kill(pid, 0)
        end)
      end)
    )
  end)
end)
