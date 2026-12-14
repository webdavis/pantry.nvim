local t = require("test.testutil")
local Helpers = require("tests.helpers")
local ansible = require("tests.helpers.ansible")
local n = Helpers.n
local eq = t.eq

local relative = function(root)
  return n.api.nvim_buf_get_name(0):sub(#root + 2)
end

t.describe("ansible gf", function()
  Helpers.new_child()

  t.it("gf anywhere on an include line opens the file it names", function()
    local root = ansible.project({
      ["roles/web/tasks/main.yml"] = { "- name: Install", "  ansible.builtin.include_tasks: install.yml" },
      ["roles/web/tasks/install.yml"] = { "- debug: msg=hi" },
    })
    ansible.setup()
    n.command("edit " .. root .. "/roles/web/tasks/main.yml")
    n.fn.cursor(2, 1)

    n.feed("gf")

    eq("roles/web/tasks/install.yml", relative(root))
  end)

  t.it("gf on a notify with two handlers lists both in a new quickfix list", function()
    local root = ansible.project({
      ["site.yml"] = ansible.playbook({ "- copy: src=a dest=/tmp/a", "  notify: restart web" }),
      ["handlers/one.yml"] = { "- name: restart web", "  debug: msg=one" },
      ["handlers/two.yml"] = { "- name: Two", "  listen: restart web", "  debug: msg=two" },
    })
    ansible.setup()
    n.command("edit " .. root .. "/site.yml")
    n.fn.cursor(7, 1)

    n.feed("gf")

    local list = n.fn.getqflist({ title = 1, items = 1 })
    eq("ansible: handlers named restart web", list.title)
    eq({ { "handlers/one.yml", 1 }, { "handlers/two.yml", 1 } }, {
      { n.fn.bufname(list.items[1].bufnr):sub(#root + 2), list.items[1].lnum },
      { n.fn.bufname(list.items[2].bufnr):sub(#root + 2), list.items[2].lnum },
    })
  end)

  t.it("gf on a file found nowhere says so and stays", function()
    local root = ansible.project({ ["site.yml"] = { "- import_playbook: nowhere.yml" } })
    ansible.setup()
    n.command("edit " .. root .. "/site.yml")

    n.feed("gf")

    eq({ "site.yml", { "ansible: no file nowhere.yml where Ansible looks" } }, {
      relative(root),
      ansible.notices(),
    })
  end)

  t.it("gf where the jar finds nothing is Neovim's own gf", function()
    local root = ansible.project({ ["site.yml"] = { "- hosts: all", "  # see notes.txt" }, ["notes.txt"] = { "x" } })
    ansible.setup()
    n.command("cd " .. root)
    n.command("edit site.yml")
    n.fn.cursor(2, 12)

    n.feed("gf")

    eq("notes.txt", relative(root))
  end)
end)
