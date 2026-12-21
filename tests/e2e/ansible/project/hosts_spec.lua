local t = require("test.testutil")
local Helpers = require("tests.helpers")
local ansible = require("tests.helpers.ansible")
local project = require("tests.helpers.ansible_project")
local n = Helpers.n
local eq = t.eq

t.describe("ansible hosts", function()
  Helpers.new_child()

  t.it("the hosts key lists the inventory, and Enter opens an ssh terminal to the host in a new tab", function()
    ansible.needs_ansible()
    local root = ansible.project({
      ["inventory.ini"] = {
        "[admin]",
        "bob ansible_host=10.0.0.5 ansible_user=deploy ansible_port=2222",
        "mouse",
      },
      ["site.yml"] = { "- hosts: admin" },
      ["bin/ssh"] = { "#!/bin/sh", 'echo "ssh-args: $*"', "sleep 30" },
    })
    vim.fn.setfperm(root .. "/bin/ssh", "rwxr-xr-x")
    project.tools(root)
    n.exec_lua("vim.env.PATH = ... .. '/bin:' .. vim.env.PATH", root)
    ansible.setup({ keys = { ["<leader>as"] = "hosts" } })
    n.command("edit " .. root .. "/site.yml")

    Helpers.type_keys("<Bslash>as")
    ansible.wait_for("return vim.api.nvim_buf_get_lines(0, 0, -1, false)[1]:find('bob', 1, true) ~= nil")
    local listed = n.api.nvim_buf_get_lines(0, 0, -1, false)
    Helpers.type_keys("<CR>")

    eq({ "  bob     admin", "  mouse   admin" }, listed)
    ansible.wait_for("return vim.api.nvim_get_mode().mode == 'c'")
    eq("This runs the project's inventory and plugins. Continue? [y/N] ", n.fn.getcmdprompt())
    Helpers.type_keys("y", "<CR>")
    local waiting = { n.fn.tabpagenr("$"), n.api.nvim_buf_get_lines(0, 0, -1, false)[1] }
    pcall(Helpers.type_keys, "o", "typed early", "<Esc>")
    ansible.wait_for([[
      return vim.bo.buftype == "terminal"
        and table.concat(vim.api.nvim_buf_get_lines(0, 0, -1, false), "\n"):find("ssh-args: -p 2222 deploy@10.0.0.5", 1, true) ~= nil
    ]])
    eq({ 2, "ansible: looking up how to reach bob" }, waiting)
    eq(2, n.fn.tabpagenr("$"))
  end)

  t.it("with an inventory script, the hosts key asks before it runs any code of the project", function()
    ansible.needs_ansible()
    local root = project.trapped()
    project.tools(root)
    ansible.setup({ keys = { ["<leader>as"] = "hosts" } })
    n.command("edit " .. root .. "/site.yml")

    Helpers.type_keys("<Bslash>as")
    ansible.wait_for("return vim.api.nvim_get_mode().mode == 'c'")
    local question = n.fn.getcmdprompt()
    Helpers.type_keys("n", "<CR>")
    local refused = project.marks(root)
    Helpers.type_keys("<Bslash>as")
    ansible.wait_for("return vim.api.nvim_get_mode().mode == 'c'")
    Helpers.type_keys("y", "<CR>")
    ansible.wait_for("return vim.api.nvim_buf_get_lines(0, 0, -1, false)[1]:find('localhost', 1, true) ~= nil")

    eq("This runs the project's inventory and plugins. Continue? [y/N] ", question)
    eq({}, refused)
    eq(true, vim.tbl_contains(project.marks(root), "MARK-inventory"))
  end)
end)
