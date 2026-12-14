local t = require("test.testutil")
local tasks = require("pantry.ansible.results.core.tasks")
local eq = t.eq

local PLAYBOOK = {
  "---",
  "- name: Web",
  "  hosts: web",
  "  become: true",
  "  roles:",
  "    - common",
  "  tasks:",
  "    - name: Install nginx",
  "      package:",
  "        name: nginx",
  "      notify: Restart nginx",
  "",
  "    - name: Guarded",
  "      block:",
  "        - name: Inside",
  "          debug:",
  "            msg: in",
  "    - name: Last",
  "      debug:",
  "        msg: last",
  "  handlers:",
  "    - name: Restart nginx",
  "      service:",
  "        name: nginx",
  "- name: Db",
  "  hosts: db",
  "  tasks:",
  "  - name: Dump",
  "    command: dump",
}

local names = function(picked)
  return vim.tbl_map(function(item)
    return PLAYBOOK[item.first]
  end, picked.items)
end

t.describe("ansible task runs", function()
  t.it("the cursor anywhere in a task picks that task", function()
    eq({ "    - name: Install nginx" }, names(tasks.pick(PLAYBOOK, 10, 10, "playbook")))
  end)

  t.it("a selection picks every task it touches", function()
    eq({ "    - name: Install nginx", "    - name: Guarded" }, names(tasks.pick(PLAYBOOK, 9, 13, "playbook")))
  end)

  t.it("a task inside a block is refused, so the run never widens to the block", function()
    eq({ nil, "nested" }, { tasks.pick(PLAYBOOK, 16, 16, "playbook") })
  end)

  t.it("the block itself can be picked", function()
    eq({ "    - name: Guarded" }, names(tasks.pick(PLAYBOOK, 13, 13, "playbook")))
  end)

  t.it("a selection across two plays, a handler and a play's header are refused", function()
    local two = { "- hosts: a", "  tasks:", "    - debug:", "- hosts: b", "  tasks:", "    - debug:" }
    eq({ nil, "plays" }, { tasks.pick(two, 3, 6, "playbook") })
    eq({ nil, "handler" }, { tasks.pick(PLAYBOOK, 23, 23, "playbook") })
    eq({ nil, "no_task" }, { tasks.pick(PLAYBOOK, 3, 3, "playbook") })
  end)

  t.it("a task in a sequence at the key's own indent is found", function()
    eq({ "  - name: Dump" }, names(tasks.pick(PLAYBOOK, 28, 28, "playbook")))
  end)

  t.it("the playbook for picked tasks keeps the play's header and handlers and leaves out its roles", function()
    local picked = tasks.pick(PLAYBOOK, 20, 20, "playbook")

    local lines, spans = tasks.playbook(PLAYBOOK, picked)

    eq({
      "- name: Web",
      "  hosts: web",
      "  become: true",
      "  tasks:",
      "    - name: Last",
      "      debug:",
      "        msg: last",
      "  handlers:",
      "    - name: Restart nginx",
      "      service:",
      "        name: nginx",
    }, lines)
    eq({ { from = 5, count = 3, line = 18 } }, spans)
  end)

  t.it("tasks of a tasks file move to the left edge of their own file", function()
    local file = { "- name: One", "  debug:", "    msg: one", "- name: Two", "  debug:", "    msg: two" }

    local lines, spans = tasks.tasks_file(file, tasks.pick(file, 5, 5, "tasks"))

    eq({ "- name: Two", "  debug:", "    msg: two" }, lines)
    eq({ { from = 1, count = 3, line = 4 } }, spans)
  end)

  t.it("an indentless play sequence moves its tasks under its own tasks key", function()
    local picked = tasks.pick(PLAYBOOK, 28, 28, "playbook")

    local lines = tasks.playbook(PLAYBOOK, picked)

    eq({ "- name: Db", "  hosts: db", "  tasks:", "    - name: Dump", "      command: dump" }, lines)
  end)

  t.it("a role's meta that lists dependencies is told apart from one that lists none", function()
    eq(true, tasks.depends({ "galaxy_info:", "  author: me", "dependencies:", "  - role: common" }))
    eq(true, tasks.depends({ "dependencies: [common]" }))
    eq(false, tasks.depends({ "dependencies: []" }))
    eq(false, tasks.depends({ "galaxy_info:", "  author: me", "dependencies:", "", "# none" }))
    eq(false, tasks.depends({}))
  end)

  t.it("only the task files of Neovims that are gone are stale", function()
    local alive = function(pid)
      return pid == 42
    end

    eq(
      { ".pantry-task-7-1.yml" },
      tasks.stale({ ".pantry-task-7-1.yml", ".pantry-task-42-3.yml", "site.yml", ".pantry-task-x.yml" }, alive)
    )
  end)

  t.it("a task run of a role writes its tasks beside the file and its playbook beside the roles folder", function()
    local file = { "- name: One", "  debug:", "    msg: one" }
    local options = { limit = { "lab" }, tags = { "web" }, vars = {}, verbosity = 0, check = true }

    local spec = tasks.spec({
      target = { root = "/lab", kind = "role", path = "/lab/roles/web", name = "web" },
      source = { path = "/lab/roles/web/tasks/main.yml", lines = file },
      kind = "tasks",
      picked = tasks.pick(file, 1, 1, "tasks"),
      options = options,
      hosts = { "lab" },
      file = ".pantry-task-9-1.yml",
      name = "main.yml · 1 task",
    })

    eq("/lab/.pantry-task-9-1.yml", spec.playbook)
    eq(file, spec.files["/lab/roles/web/tasks/.pantry-task-9-1.yml"])
    eq('        tasks_from: ".pantry-task-9-1.yml"', spec.files[spec.playbook][7])
    eq({ "run", {}, true }, { spec.mode, spec.args, spec.narrowed })
    eq({
      temp = "/lab/roles/web/tasks/.pantry-task-9-1.yml",
      from = 1,
      count = 3,
      source = "/lab/roles/web/tasks/main.yml",
      line = 1,
    }, spec.remap[1])
  end)
end)
