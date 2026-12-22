local t = require("test.testutil")
local Helpers = require("tests.helpers")
local ansible = require("tests.helpers.ansible")
local project = require("tests.helpers.ansible_project")
local n = Helpers.n
local eq = t.eq

local open = function()
  local root = project.trapped()
  project.tools(root)
  ansible.ui()
  ansible.setup()
  n.command("edit " .. root .. "/site.yml")
  return root
end

local answer = function(keys)
  ansible.wait_for("return vim.fn.getcmdtype() == '@'")
  local asked = n.fn.getcmdprompt()
  Helpers.type_keys(keys, "<CR>")
  return asked
end

local picker_shows = function(text)
  ansible.wait_for(
    "return table.concat(vim.api.nvim_buf_get_lines(0, 0, -1, false), '\\n'):find(arg, 1, true) ~= nil",
    text
  )
end

t.describe("ansible host pickers in a folder that is not trusted", function()
  Helpers.new_child()

  t.it("the task picker asks before it reads the inventory, and runs it only after a yes", function()
    ansible.needs_ansible()
    local root = open()
    n.command("12")

    Helpers.type_keys(":Ansible task<CR>")
    local asked = answer("n")
    picker_shows("Could not read the inventory: its folder")
    local refused = project.marks(root)
    Helpers.type_keys("q")
    Helpers.type_keys(":Ansible task<CR>")
    answer("y")
    picker_shows("localhost")

    eq(ansible.question(root), asked)
    eq({}, refused)
    eq(true, vim.tbl_contains(project.marks(root), "MARK-inventory"))
  end)

  t.it("the host field of the options screen asks before it reads the inventory", function()
    ansible.needs_ansible()
    local root = open()
    n.command("Ansible options")

    Helpers.type_keys("h")
    ansible.wait_for("return vim.fn.getcmdtype() == '@'")
    local scope = n.exec_lua([[
      for _, win in ipairs(vim.api.nvim_list_wins()) do
        local config = vim.api.nvim_win_get_config(win)
        if config.title and config.title[1][1] == " Project trust " then
          return { config.focusable, vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(win), 0, 1, false)[1] }
        end
      end
    ]])
    local asked = answer("n")
    eq({ false, " Allow until Neovim quits" }, scope)
    picker_shows("Could not read the inventory: its folder")

    eq({ ansible.question(root), {} }, { asked, project.marks(root) })
  end)
end)
