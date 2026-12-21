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
            vim.cmd("silent! cclose")
            vim.cmd("edit! " .. vim.fn.fnameescape(path))
            vim.api.nvim_win_set_cursor(0, { row, col - 1 })
            pcall(vim.api.nvim_feedkeys, vim.keycode(key), "mx", false)
          end
        end
      end
    end
    vim.cmd("silent! fclose!")
    vim.cmd("silent! cclose")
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

  t.it("the warnings, completion, uses and the outline run none of the project's code", function()
    ansible.needs_ansible()
    local root = project.trapped()
    project.tools(root)
    ansible.setup({ keys = { ["<leader>au"] = "uses", ["<leader>ai"] = "outline" } })

    press_everywhere(root, { "<Bslash>au", "<Bslash>ai", "A<C-x><C-o><Esc>" })
    n.exec_lua("require('pantry.ansible').completions()")
    ansible.wait_for("return #vim.api.nvim_get_proc_children(vim.fn.getpid()) == 0")

    eq({}, project.marks(root))
  end)

  t.it("evaluate runs the project's code only after a yes, and asks again for a value that needs the roles", function()
    ansible.needs_ansible()
    local root = project.trapped()
    project.tools(root)
    ansible.setup({ keys = { ["<leader>ae"] = "evaluate" } })
    n.command("edit " .. root .. "/site.yml")
    local ask = function()
      ansible.wait_for("return vim.api.nvim_get_mode().mode == 'c'")
      return n.fn.getcmdprompt()
    end
    local evaluate = function(word, answer)
      n.fn.search(word)
      Helpers.type_keys("v", "e", "<Bslash>ae")
      local asked = ask()
      Helpers.type_keys(answer, "<CR>")
      return asked
    end

    local first = evaluate("greeting }}", "n")
    local refused = project.marks(root)
    evaluate("greeting }}", "y")
    ansible.wait_for("return vim.api.nvim_get_current_line():find('localhost', 1, true) ~= nil")
    Helpers.type_keys("<CR>")
    ansible.wait_for("return #vim.api.nvim_get_proc_children(vim.fn.getpid()) == 0")
    n.command("fclose!")
    n.fn.search("web_port")
    Helpers.type_keys("v", "e", "<Bslash>ae")
    ansible.wait_for("return vim.api.nvim_get_current_line():find('localhost', 1, true) ~= nil")
    Helpers.type_keys("<CR>")
    local roles = ask()
    Helpers.type_keys("y", "<CR>")
    ansible.wait_for("return #vim.api.nvim_get_proc_children(vim.fn.getpid()) == 0")

    eq("This runs the project's inventory and plugins. Continue? [y/N] ", first)
    eq({}, refused)
    eq(
      "This runs the project's inventory and plugins, and loads the play's roles for the value. Continue? [y/N] ",
      roles
    )
    eq(
      { "MARK-filter", "MARK-inventory" },
      vim.tbl_filter(function(mark)
        return mark ~= "MARK-callback"
      end, project.marks(root))
    )
  end)
end)
