local t = require("test.testutil")
local Helpers = require("tests.helpers")
local ansible = require("tests.helpers.ansible")
local n = Helpers.n
local screen = Helpers.screen()
local eq = t.eq

local PLAYBOOK = ansible.playbook({
  "- name: One",
  "  debug:",
  "    msg: one",
  "- name: Two",
  "  debug:",
  "    msg: two",
  "- name: Three",
  "  debug:",
  "    msg: three",
  "- name: Guarded",
  "  block:",
  "    - name: Inside",
  "      debug:",
  "        msg: in",
})

local open = function(files, path, command)
  local root = ansible.project(files)
  ansible.setup({ keys = { ["<leader>at"] = "task" }, command = command, trusted_folders = { root } })
  n.exec_lua([[
    require("pantry.ansible.run").runner.listen({ finished = function(run) _G.ansible_last_run = run end })
  ]])
  n.command("edit " .. root .. "/" .. path)
  return root
end

local choose_localhost = function()
  n.exec_lua([[vim.wait(60000, function()
    return (vim.api.nvim_buf_get_lines(0, 2, 3, false)[1] or ""):find("localhost") ~= nil
  end, 50)]])
  Helpers.type_keys("<Space>", "<CR>")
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

t.describe("ansible task runs", function()
  Helpers.new_child()

  t.it("the task under the cursor runs alone on the chosen host and gets its badge", function()
    local command = ansible.needs_ansible()
    local root = open({ ["site.yml"] = PLAYBOOK }, "site.yml", command)
    n.command("10")

    n.command("Ansible task")
    choose_localhost()

    ansible.wait_notice("ansible #1 site.yml · 1 task done")
    eq({ "Two" }, ran_tasks())
    t.matches("^%- name: Two +ok 1  %d+s$", screen.line(9))
    eq({}, vim.fn.glob(root .. "/.pantry-task-*", true, true))
  end)

  t.it("the selected tasks run together", function()
    local command = ansible.needs_ansible()
    open({ ["site.yml"] = PLAYBOOK }, "site.yml", command)
    n.command("6")

    Helpers.type_keys("V", "4j", "<Bslash>at")
    choose_localhost()

    ansible.wait_notice("ansible #1 site.yml · 2 tasks done")
    eq({ "One", "Two" }, ran_tasks())
  end)

  t.it("a task inside a block is refused and nothing runs", function()
    open({ ["site.yml"] = PLAYBOOK }, "site.yml")
    n.command("19")

    n.command("Ansible task")

    eq({ "ansible: that task is inside a block. Select the whole block to run it." }, ansible.notices())
    eq("", n.api.nvim_win_get_config(0).relative)
  end)

  t.it("a task of a role runs inside its role, so the role's defaults apply", function()
    local command = ansible.needs_ansible()
    open({
      ["roles/greet/defaults/main.yml"] = { "greeting: hello from defaults" },
      ["roles/greet/tasks/main.yml"] = {
        "- name: Skip me",
        "  fail:",
        "    msg: should not run",
        "- name: Greet",
        "  debug:",
        "    msg: '{{ greeting }}'",
      },
    }, "roles/greet/tasks/main.yml", command)
    n.command("set filetype=yaml")
    n.command("let b:yamlect_type = 'ansible.tasks'")
    n.command("5")

    n.command("Ansible task")
    choose_localhost()

    ansible.wait_notice("ansible #1 main.yml · 1 task done")
    eq({ "greet : Greet" }, ran_tasks())
    t.matches("^%- name: Greet +ok 1  %d+s$", screen.line(4))
  end)

  t.it("a task of a role that depends on other roles is refused, so nothing else runs", function()
    open({
      ["roles/web/meta/main.yml"] = { "dependencies:", "  - role: common" },
      ["roles/web/tasks/main.yml"] = { "- name: Web one", "  debug:", "    msg: one" },
    }, "roles/web/tasks/main.yml")
    n.command("set filetype=yaml")
    n.command("let b:yamlect_type = 'ansible.tasks'")

    n.command("Ansible task")

    eq({ "ansible: role web has dependencies, which would run too." }, ansible.notices())
    eq("", n.api.nvim_win_get_config(0).relative)
  end)

  t.it("a task run does not run again once its file changed, so no badge lands on another task", function()
    local command = ansible.needs_ansible()
    open({ ["site.yml"] = PLAYBOOK }, "site.yml", command)
    n.command("10")
    n.command("Ansible task")
    choose_localhost()
    ansible.wait_notice("ansible #1 site.yml · 1 task done")
    n.exec_lua("vim.uv.sleep(1100)")
    n.api.nvim_buf_set_lines(0, 5, 5, false, { "- name: Added", "  debug:", "    msg: added" })
    n.command("write")

    n.command("Ansible run-last")

    eq("ansible: site.yml changed since its tasks were chosen.", ansible.notices()[2])
    eq(nil, screen.line(9):find("ok"))
  end)

  t.it("task files left by a Neovim that is gone are removed at the next task run", function()
    local command = ansible.needs_ansible()
    local root =
      open({ ["site.yml"] = PLAYBOOK, [".pantry-task-999999-1.yml"] = { "- hosts: all" } }, "site.yml", command)
    n.command("10")

    n.command("Ansible task")
    choose_localhost()

    ansible.wait_notice("ansible #1 site.yml · 1 task done")
    eq({}, vim.fn.glob(root .. "/.pantry-task-*", true, true))
  end)

  t.it("an edit saved in the same second as the task run started still stops a rerun", function()
    local root = open({ ["site.yml"] = PLAYBOOK }, "site.yml", { "true" })
    local temp = root .. "/.pantry-task-0-1.yml"
    n.exec_lua(
      [[
      local root, temp = ...
      local source = root .. "/site.yml"
      require("pantry.ansible.run").runner.start({
        root = root, kind = "playbook", path = source, name = "site.yml · 1 task", mode = "run",
        playbook = temp, files = { [temp] = { "- hosts: all" } }, args = {}, narrowed = true,
        remap = { { temp = temp, from = 1, count = 1, source = source, line = 4 } },
      })
      vim.fn.writefile({ "- hosts: all", "  tasks: []" }, source)
    ]],
      root,
      temp
    )
    ansible.wait_notice("ansible #1 site.yml · 1 task done")

    n.command("Ansible run-last")

    eq("ansible: site.yml changed since its tasks were chosen.", ansible.notices()[2])
  end)
end)
