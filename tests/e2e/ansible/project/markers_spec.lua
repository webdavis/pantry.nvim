local t = require("test.testutil")
local Helpers = require("tests.helpers")
local ansible = require("tests.helpers.ansible")
local project = require("tests.helpers.ansible_project")
local n = Helpers.n
local eq = t.eq

local FILES = { "site.yml", "roles/web/tasks/main.yml", "group_vars/all.yml", "templates/motd.j2" }

-- Presses each key on the first letter of every word of each file, then waits for every process it started.
local press_everywhere = function(root, keys)
  n.command("command! -nargs=* Look echo")
  n.command("set keywordprg=:Look")
  n.exec_lua(
    [[
    local root, files, keys = ...
    for _, name in ipairs(files) do
      local path = root .. "/" .. name
      vim.cmd.edit(path)
      for row, line in ipairs(vim.api.nvim_buf_get_lines(0, 0, -1, false)) do
        for col in line:gmatch("()%S+") do
          for _, key in ipairs(keys) do
            vim.cmd("silent! fclose!")
            vim.cmd.edit(path)
            vim.api.nvim_win_set_cursor(0, { row, col - 1 })
            pcall(vim.api.nvim_feedkeys, key, "mx", false)
          end
        end
      end
    end
    vim.cmd("silent! fclose!")
  ]],
    root,
    FILES,
    keys
  )
  ansible.wait_for("return #vim.api.nvim_get_proc_children(vim.fn.getpid()) == 0")
end

t.describe("ansible reading a project", function()
  Helpers.new_child()

  t.it("opening a file, and gf and K on every word of it, run none of the project's code", function()
    ansible.needs_ansible()
    local root = project.trapped()
    project.tools(root)
    ansible.setup()

    press_everywhere(root, { "K", "gf" })

    eq({}, project.marks(root))
    eq({}, vim.fn.glob(root .. "/.pantry-eval-*", true, true))
  end)
end)
