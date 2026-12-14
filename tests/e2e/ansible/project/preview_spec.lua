local t = require("test.testutil")
local Helpers = require("tests.helpers")
local ansible = require("tests.helpers.ansible")
local project = require("tests.helpers.ansible_project")
local n = Helpers.n
local eq = t.eq

local render = function(columns)
  local root = ansible.project({
    ["group_vars/all.yml"] = { "port: 2222" },
    ["roles/motd/templates/motd.j2"] = { "Welcome to {{ inventory_hostname }}.", "ssh -p {{ port }}" },
  })
  project.tools(root)
  n.command("set columns=" .. columns)
  ansible.setup({ keys = { ["<leader>ap"] = "preview" } })
  n.command("edit " .. root .. "/roles/motd/templates/motd.j2")
  local source = n.api.nvim_get_current_win()
  Helpers.type_keys("<Bslash>ap")
  ansible.wait_for("return vim.api.nvim_get_current_line():find('localhost', 1, true) ~= nil")
  Helpers.type_keys("<CR>")
  ansible.wait_for("return vim.api.nvim_get_mode().mode == 'c'")
  local question = n.fn.getcmdprompt()
  Helpers.type_keys("y", "<CR>")
  ansible.wait_for("return #vim.api.nvim_tabpage_list_wins(0) == 2")
  local rendered = n.exec_lua(
    [[
    for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
      if win ~= ... then
        return vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(win), 0, -1, false)
      end
    end
  ]],
    source
  )
  return rendered, source, question
end

t.describe("ansible template preview", function()
  Helpers.new_child()

  t.it("the preview key renders the template for the host picked, to the right of it, and keeps the cursor", function()
    ansible.needs_ansible()

    local rendered, source, question = render(80)

    eq({ "Welcome to localhost.", "ssh -p 2222" }, rendered)
    eq("row", n.fn.winlayout()[1])
    eq(source, n.api.nvim_get_current_win())
    eq("This runs the project's inventory and plugins. Continue? [y/N] ", question)
  end)

  t.it("in a narrow editor the rendered template goes below its source", function()
    ansible.needs_ansible()

    local rendered = render(43)

    eq({ "Welcome to localhost.", "ssh -p 2222" }, rendered)
    eq("col", n.fn.winlayout()[1])
  end)

  t.it("the preview key in a file that is no template says so", function()
    local root = ansible.project({ ["site.yml"] = { "- hosts: all" } })
    ansible.setup({ keys = { ["<leader>ap"] = "preview" } })
    n.command("edit " .. root .. "/site.yml")

    Helpers.type_keys("<Bslash>ap")

    eq({ "ansible: site.yml is no Jinja template of the project" }, ansible.notices())
  end)
end)
