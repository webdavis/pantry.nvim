local t = require("test.testutil")
local changed = require("pantry.foyer.changed")
local model = require("pantry.foyer.model")
local project_files = require("pantry.foyer.project")
local porcelain = require("tests.helpers.foyer").porcelain
local eq = t.eq

t.describe("foyer model", function()
  local build = function(config, facts)
    config = vim.tbl_extend("force", {
      limit = 9,
      untracked = true,
      ignored = true,
      tasks = { source = "TASKS.md", limit = 3, title = "Tasks" },
      pins = {},
      actions = {},
    }, config)
    facts = vim.tbl_extend("force", { root = "/work/pantry", recent = {} }, facts)
    local project = project_files.new(facts.root, {
      exists = facts.exists or function()
        return true
      end,
      realpath = facts.realpath or function(path)
        return path
      end,
    })
    return model.build(config, {
      root = project.root,
      branch = changed.branch(facts.status),
      files = not facts.unanswered and changed.files(facts.status, project.root) or nil,
      unstaged = facts.unstaged,
      staged = facts.staged,
      recent = project.recent(facts.recent),
      ignored = facts.ignored,
      tasks = facts.tasks,
      pins = project.pins(config.pins),
      recent_drawn = facts.recent_drawn,
    })
  end

  local section = function(built, title)
    for _, found in ipairs(built.sections) do
      if found.title == title then
        return found
      end
    end
  end

  local targets = function(found)
    local listed = {}
    for _, row in ipairs(found and found.rows or {}) do
      table.insert(listed, row.target)
    end
    return listed
  end

  t.it("the header names the project folder and the branch", function()
    eq({ folder = "pantry", branch = "main" }, build({}, { status = porcelain("main") }).header)
  end)

  t.it("outside a repository the header is the folder alone", function()
    eq({ folder = "pantry" }, build({}, {}).header)
  end)

  t.it("a screen has a choice only when some row does something", function()
    local deleted = build({}, { status = porcelain("main", ".D gone.lua") })
    local changed = build({}, { status = porcelain("main", ".M one.lua") })

    eq(
      { false, false, true },
      { model.has_choice(build({}, {})), model.has_choice(deleted), model.has_choice(changed) }
    )
  end)

  t.it("the sections come in order: Changed, Recent, Tasks, Project files, and empty ones are left out", function()
    local built = build({ pins = { r = "README.md" } }, {
      status = porcelain("main", ".M one.lua"),
      recent = { "/work/pantry/two.lua" },
      tasks = { name = "TASKS.md", items = { { text = "Write the docs" } } },
    })

    eq(
      { "Changed", "Recent", "Tasks", "Project files" },
      vim.tbl_map(function(found)
        return found.title
      end, built.sections)
    )
    eq({}, build({}, {}).sections)
  end)

  t.it("a changed row carries its path inside the project, its status letter and its line counts", function()
    local built = build({}, {
      status = porcelain("main", "MM lua/one.lua", ".M two.lua"),
      unstaged = "4\t1\tlua/one.lua\0",
      staged = "2\t0\tlua/one.lua\0",
    })

    local rows = section(built, "Changed").rows
    eq({ "lua/one.lua", "M", 6, 1 }, { rows[1].text, rows[1].status, rows[1].added, rows[1].removed })
    eq({ nil, nil }, { rows[2].added, rows[2].removed })
  end)

  t.it("a file inside an untracked folder is not a recent file, whatever untracked says", function()
    local facts =
      { status = porcelain("main", "?? untr/"), recent = { "/work/pantry/untr/inside.txt", "/work/pantry/one.lua" } }

    local kept = build({}, facts)
    local left_out = build({ untracked = false }, facts)

    eq({ "/work/pantry/one.lua" }, targets(section(kept, "Recent")))
    eq({ "/work/pantry/one.lua" }, targets(section(left_out, "Recent")))
  end)

  t.it("an untracked folder is one row that does nothing", function()
    local built = build({}, { status = porcelain("main", "?? node_modules/") })

    eq(
      { { path = "/work/pantry/node_modules/", text = "node_modules/", status = "?" } },
      section(built, "Changed").rows
    )
  end)

  t.it("a deleted file is a row that does nothing", function()
    local built = build({}, { status = porcelain("main", "MD gone.lua") })

    eq({ { path = "/work/pantry/gone.lua", text = "gone.lua", status = "D" } }, section(built, "Changed").rows)
  end)

  t.it("no line is counted until git has answered for both the staged and the unstaged lines", function()
    local built = build({}, { status = porcelain("main", "MM one.lua"), unstaged = "4\t1\tone.lua\0" })

    eq(nil, section(built, "Changed").rows[1].added)
  end)

  t.it("the changed section counts its files and is capped by limit", function()
    local built = build({ limit = 1 }, { status = porcelain("main", ".M one.lua", ".M two.lua") })

    eq(
      { true, 1, 2 },
      { section(built, "Changed").counted, section(built, "Changed").cap, #section(built, "Changed").rows }
    )
  end)

  t.it("recent files that are also changed take the one changed row", function()
    local built = build(
      {},
      { status = porcelain("main", ".M one.lua"), recent = { "/work/pantry/one.lua", "/work/pantry/two.lua" } }
    )

    eq({ "/work/pantry/two.lua" }, targets(section(built, "Recent")))
  end)

  t.it("a recent file outside the project, or gone, is left out", function()
    local exists = function(path)
      return path ~= "/work/pantry/gone.lua"
    end

    local built = build({}, {
      recent = { "/elsewhere/two.lua", "/work/pantry-old/three.lua", "/work/pantry/gone.lua", "/work/pantry/four.lua" },
      exists = exists,
    })

    eq({ "/work/pantry/four.lua" }, targets(section(built, "Recent")))
  end)

  t.it("ignored = false leaves out the recent files git ignores, and shows none before git answers", function()
    local recent = { "/work/pantry/build.log", "/work/pantry/one.lua" }
    local ignored = { ["/work/pantry/build.log"] = true }

    eq(nil, section(build({ ignored = false }, { recent = recent }), "Recent"))
    eq(
      { "/work/pantry/one.lua" },
      targets(section(build({ ignored = false }, { recent = recent, ignored = ignored }), "Recent"))
    )
    eq(2, #section(build({ ignored = true }, { recent = recent, ignored = ignored }), "Recent").rows)
  end)

  t.it("recent files wait for git status, so a changed file is never first shown as merely recent", function()
    local built = build({}, { unanswered = true, recent = { "/work/pantry/one.lua" } })

    eq(nil, section(built, "Recent"))
  end)

  t.it("recent rows already drawn stay when git reports changes later", function()
    local recent = { "/work/pantry/1.lua", "/work/pantry/2.lua", "/work/pantry/3.lua" }

    local built = build({ limit = 3 }, { status = porcelain("main", ".M one.lua"), recent = recent, recent_drawn = 3 })

    eq(recent, targets(section(built, "Recent")))
  end)

  t.it("limit counts the changed and the recent rows together", function()
    local built = build({ limit = 2 }, {
      status = porcelain("main", ".M one.lua"),
      recent = { "/work/pantry/two.lua", "/work/pantry/three.lua" },
    })

    eq({ "/work/pantry/two.lua" }, targets(section(built, "Recent")))
  end)

  t.it("untracked = false leaves untracked files out of Changed and out of Recent", function()
    local built = build({ untracked = false }, {
      status = porcelain("main", ".M one.lua", "?? notes.txt"),
      recent = { "/work/pantry/notes.txt", "/work/pantry/two.lua" },
    })

    eq({ "/work/pantry/one.lua" }, targets(section(built, "Changed")))
    eq({ "/work/pantry/two.lua" }, targets(section(built, "Recent")))
  end)

  t.it("a recent file reached through a symlink takes the one row of its changed file", function()
    local realpath = function(path)
      return (path:gsub("^/var/", "/private/var/"))
    end

    local built = build({}, {
      root = "/var/pantry",
      status = porcelain("main", ".M lua/one.lua"),
      recent = { "/var/pantry/lua/one.lua" },
      realpath = realpath,
    })

    eq(
      { { "/private/var/pantry/lua/one.lua" }, "lua/one.lua" },
      { targets(section(built, "Changed")), section(built, "Changed").rows[1].text }
    )
    eq(nil, section(built, "Recent"))
  end)

  t.it("the tasks section names its source and lists the first tasks, with due date and priority", function()
    local item = { text = "Write the docs", due = "today", priority = 1, path = "TASKS.md" }
    local items = { item, { text = "Two", priority = "high" }, { text = "Three" }, { text = "Four" } }

    local found = section(build({}, { tasks = { name = "chores", items = items } }), "Tasks")

    eq({ "Tasks", "chores", 3 }, { found.title, found.context, #found.rows })
    eq(
      { "task 1", item, "Write the docs", "today  P1" },
      { found.rows[1].target, found.rows[1].item, found.rows[1].text, found.rows[1].right }
    )
    eq("high", found.rows[2].right)
    eq(nil, found.rows[3].right)
  end)

  t.it("a task with no path does nothing, unless tasks.open opens it", function()
    local items = { { text = "Call the bank" }, { text = "Fix the exit", path = "TASKS.md" } }
    local open = function() end

    local plain = section(build({}, { tasks = { name = "chores", items = items } }), "Tasks")
    local opened = section(
      build({ tasks = { limit = 3, title = "Tasks", open = open } }, { tasks = { name = "chores", items = items } }),
      "Tasks"
    )

    eq({ "task 2" }, targets(plain))
    eq({ "task 1", "task 2" }, targets(opened))
  end)

  t.it("a task source that failed shows what failed as a row that does nothing", function()
    local found = section(build({}, { tasks = { name = "chores", problem = "chores printed no JSON" } }), "Tasks")

    eq({ { text = "chores printed no JSON" } }, found.rows)
  end)

  t.it("tasks = false leaves the tasks out", function()
    eq({}, build({ tasks = false }, { tasks = { name = "TASKS.md", items = { { text = "One" } } } }).sections)
  end)

  t.it("the pins that exist, then the actions, are listed under Project files in letter order", function()
    local exists = function(path)
      return path ~= "/work/pantry/justfile"
    end
    local find = function() end

    local found = section(
      build({
        pins = { r = "README.md", J = "justfile", a = "AGENTS.md" },
        actions = { f = { desc = "find", action = find } },
      }, { exists = exists }),
      "Project files"
    )

    eq({
      { target = "pin a", key = "a", path = "/work/pantry/AGENTS.md", text = "AGENTS.md" },
      { target = "pin r", key = "r", path = "/work/pantry/README.md", text = "README.md" },
      { target = "action f", key = "f", action = find, text = "find" },
    }, found.rows)
  end)
end)
