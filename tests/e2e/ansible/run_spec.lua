local t = require("test.testutil")
local Helpers = require("tests.helpers")
local ansible = require("tests.helpers.ansible")
local n = Helpers.n
local eq = t.eq

t.describe("ansible run", function()
  Helpers.new_child()

  t.it("run plays the playbook in a hidden terminal, keeps the cursor in the file and says when it ends", function()
    ansible.needs_ansible()
    local root =
      ansible.project({ ["site.yml"] = ansible.playbook({ "- name: Say hello", "  debug:", "    msg: hi" }) })
    ansible.setup({ keys = { ["<leader>ar"] = "run" } })
    n.command("edit " .. root .. "/site.yml")
    local windows = n.fn.winnr("$")

    Helpers.type_keys("<Bslash>ar")

    eq({ root .. "/site.yml", windows }, { n.api.nvim_buf_get_name(0), n.fn.winnr("$") })
    ansible.wait_notice("ansible #1 site.yml done  1 ok")
  end)

  t.it("dry run runs with --check, so a copy changes nothing", function()
    ansible.needs_ansible()
    local root = ansible.project({})
    vim.fn.writefile(
      ansible.playbook({ "- name: Copy", "  copy:", '    content: "hi"', "    dest: " .. root .. "/out.txt" }),
      root .. "/site.yml"
    )
    ansible.setup()
    n.command("edit " .. root .. "/site.yml")

    n.command("Ansible dry-run")

    ansible.wait_notice("ansible #1 site.yml dry run done  1 ok")
    eq(0, vim.fn.filereadable(root .. "/out.txt"))
  end)

  t.it("a failing playbook says failed and its exit", function()
    ansible.needs_ansible()
    local root = ansible.project({ ["site.yml"] = ansible.playbook({ "- name: Fail", "  fail:", "    msg: broken" }) })
    ansible.setup()
    n.command("edit " .. root .. "/site.yml")

    n.command("Ansible run")

    ansible.wait_notice("ansible #1 site.yml failed  1 failed")
  end)

  t.it("run last repeats the project's last run with its mode, from any file of the project", function()
    ansible.needs_ansible()
    local root =
      ansible.project({ ["site.yml"] = ansible.playbook({ "- name: Say hello", "  debug:", "    msg: hi" }) })
    ansible.setup()
    n.command("edit " .. root .. "/site.yml")
    n.command("Ansible dry-run")
    ansible.wait_notice("ansible #1 site.yml dry run done")
    n.command("edit " .. root .. "/inventory.ini")

    n.command("Ansible run-last")

    ansible.wait_notice("ansible #2 site.yml dry run done")
  end)

  t.it("a program that ends before Neovim has set up its run still ends the run with a notice", function()
    local root = ansible.project({ ["site.yml"] = { "- hosts: all" } })
    ansible.setup({ command = { "true" } })
    -- A busy Neovim can learn that a quick program ended before jobstart returns.
    n.exec_lua([[
      local jobstart = vim.fn.jobstart
      vim.fn.jobstart = function(...)
        local job = jobstart(...)
        while pcall(vim.fn.jobpid, job) do
          vim.uv.run("once")
        end
        return job
      end
    ]])
    n.command("edit " .. root .. "/site.yml")

    n.command("Ansible run")

    ansible.wait_notice("ansible #1 site.yml done")
  end)

  t.it("run saves the changed files of the project first", function()
    local root = ansible.project({ ["site.yml"] = { "- hosts: all" }, ["vars.yml"] = { "a: 1" } })
    ansible.setup({ command = { "true" } })
    n.command("edit " .. root .. "/vars.yml")
    n.api.nvim_buf_set_lines(0, 0, -1, false, { "a: 2" })
    n.command("edit " .. root .. "/site.yml")

    n.command("Ansible run")

    eq({ "a: 2" }, vim.fn.readfile(root .. "/vars.yml"))
    ansible.wait_notice("ansible #1 site.yml done")
  end)

  t.it("run refuses to start when a changed file of the project cannot be saved", function()
    local root = ansible.project({ ["site.yml"] = { "- hosts: all" }, ["vars.yml"] = { "a: 1" } })
    ansible.setup({ command = { "true" } })
    n.command("edit " .. root .. "/vars.yml")
    n.api.nvim_buf_set_lines(0, 0, -1, false, { "a: 2" })
    n.command("setlocal readonly")
    n.command("edit " .. root .. "/site.yml")

    n.command("Ansible run")

    eq({ "ansible: could not save vars.yml, so the run did not start." }, ansible.notices())
  end)

  t.it("run in a file yamlect did not name Ansible starts nothing and says why", function()
    local root = ansible.project({ ["notes.yml"] = { "a: 1" } })
    ansible.setup({ command = { "false" } })
    n.command("edit " .. root .. "/notes.yml")

    n.command("Ansible run")

    eq({ "ansible: yamlect did not name notes.yml an Ansible file." }, ansible.notices())
  end)
end)
