local t = require("test.testutil")
local Helpers = require("tests.helpers")
local ansible = require("tests.helpers.ansible")
local n = Helpers.n
local eq = t.eq

local PLAYBOOK = ansible.playbook({
  "- name: Web",
  "  debug:",
  "    msg: web",
  "  tags: [web]",
  "- name: Database",
  "  debug:",
  "    msg: db",
  "  tags: [db]",
})

local saved_path = function()
  return vim.fs.joinpath(n.fn.stdpath("state"), "pantry", "ansible-options.json")
end

local open = function(saved, command)
  local root = ansible.project({ ["site.yml"] = PLAYBOOK })
  ansible.setup({ command = command })
  n.fn.mkdir(vim.fs.dirname(saved_path()), "p")
  n.fn.writefile({ vim.json.encode(saved and saved(root) or {}) }, saved_path())
  n.exec_lua([[
    require("pantry.ansible.run").runner.listen({ finished = function(run) _G.ansible_last_run = run end })
  ]])
  n.command("edit " .. root .. "/site.yml")
  return root
end

local ran_tasks = function()
  return n.exec_lua([[
    local names = {}
    for _, task in pairs(_G.ansible_last_run.state.tasks) do
      names[#names + 1] = task.name
    end
    table.sort(names)
    return names
  ]])
end

local float_line = function(row)
  return n.exec_lua(
    [[
    local win = vim.api.nvim_get_current_win()
    if vim.api.nvim_win_get_config(win).relative == "" then
      return false
    end
    return vim.api.nvim_buf_get_lines(0, ... - 1, ..., false)[1]
  ]],
    row
  )
end

t.describe("ansible remembered options", function()
  Helpers.new_child()

  t.it("a plain run uses the choices last made on the options screen", function()
    local command = ansible.needs_ansible()
    open(nil, command)
    n.command("Ansible options")
    Helpers.type_keys("t", "web<CR>", "R")
    ansible.wait_notice("ansible #1 site.yml done")

    n.command("Ansible run")

    ansible.wait_notice("ansible #2 site.yml done")
    eq({ "Web" }, ran_tasks())
  end)

  t.it("the options screen opens on the choices saved before a restart", function()
    open(function(root)
      return { { root = root, path = root .. "/site.yml", options = { tags = { "db" }, verbosity = 2 } } }
    end)

    n.command("Ansible options")

    eq({ "   t Tags        db", "   v Verbosity   -vv" }, { float_line(4), float_line(6) })
  end)

  t.it("a run that needs an extra var value not kept since a restart opens the options screen", function()
    open(function(root)
      return { { root = root, path = root .. "/site.yml", options = { vars = { { key = "token" } } } } }
    end)

    n.command("Ansible run")

    eq("ansible://options", n.api.nvim_buf_get_name(0))
    eq({}, ansible.notices())
  end)

  t.it("the saved choices keep an extra var's name and never its value", function()
    local command = ansible.needs_ansible()
    open(nil, command)
    n.command("Ansible options")

    Helpers.type_keys("e", "token=s3cret<CR>", "R")

    ansible.wait_notice("ansible #1 site.yml done")
    local saved = table.concat(vim.fn.readfile(saved_path()), "\n")
    eq({ { key = "token" } }, vim.json.decode(saved)[1].options.vars)
    eq(nil, saved:find("s3cret"))
  end)

  t.it("a typed extra var value is asked for again at the next run", function()
    local command = ansible.needs_ansible()
    open(nil, command)
    n.command("Ansible options")
    Helpers.type_keys("e", "token=s3cret<CR>", "R")
    ansible.wait_notice("ansible #1 site.yml done")

    n.command("Ansible run")

    eq("ansible://options", n.api.nvim_buf_get_name(0))
    Helpers.type_keys("e")
    eq("token=", n.fn.getcmdline())
  end)

  t.it("a dry run that opens the options screen keeps dry run on", function()
    open(function(root)
      return { { root = root, path = root .. "/site.yml", options = { vars = { { key = "token" } } } } }
    end)

    n.command("Ansible dry-run")

    t.matches("^   d Dry run +on", float_line(7))
  end)

  t.it("a dry run remembered on the options screen leaves a plain run a real run", function()
    open(function(root)
      return { { root = root, path = root .. "/site.yml", options = { check = true } } }
    end, { "true" })
    n.exec_lua([[require("pantry.ansible.run").runner.listen({ started = function(run) _G.mode = run.mode end })]])

    n.command("Ansible run")

    eq("run", n.exec_lua("return _G.mode"))
  end)
end)
