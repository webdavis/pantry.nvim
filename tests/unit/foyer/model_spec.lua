local t = require("test.testutil")
local changed = require("pantry.foyer.changed")
local model = require("pantry.foyer.model")
local project_files = require("pantry.foyer.project")
local eq = t.eq

t.describe("foyer model", function()
  local build = function(config, facts)
    local defaults = {
      limit = 9,
      untracked = true,
      tasks = { source = "TASKS.md", limit = 3, title = "Tasks" },
      pins = {},
      actions = {},
    }
    config = vim.tbl_extend("force", defaults, config)
    facts = vim.tbl_extend("force", {
      root = "/work/pantry",
      recent = {},
      path = "/work/pantry",
      mtimes = {},
      now = 0,
    }, facts)
    local project = project_files.new(facts.root, {
      display_path = function()
        return facts.path
      end,
      exists = facts.exists or function()
        return true
      end,
      realpath = facts.realpath or function(path)
        return path
      end,
      mtime = function(path)
        return facts.mtimes[path]
      end,
    })
    facts.project = project.root
    facts.changed = project.changed(changed.files(facts.status, facts.root))
    facts.recent = project.recent(facts.recent)
    facts.pins = project.pins(config.pins)
    local built = model.build(config, facts)
    project.date(built, facts.now)
    return built
  end

  t.it("the header names the project folder, its path, the branch, the remote and the last commit", function()
    local header = build({}, {
      status = "## main...origin/main [ahead 1]\0",
      commit = "1000\0Merge pull request #171\n",
      now = 2200,
    }).header
    eq({
      folder = "pantry",
      path = "/work/pantry",
      branch = "main",
      tracking = { ahead = 1, behind = 0 },
      commit = { age = 1200, subject = "Merge pull request #171" },
    }, header)
  end)

  t.it("outside a repository the header is just the folder and its path", function()
    eq({ folder = "pantry", path = "/work/pantry" }, build({}, { status = nil }).header)
  end)

  t.it("the header uses the supplied display path", function()
    eq("~/work/pantry", build({}, { path = "~/work/pantry" }).header.path)
  end)

  local keys_and_paths = function(section)
    return vim.tbl_map(function(row)
      return { row.key, row.path }
    end, section)
  end

  t.it("changed files take the first digits", function()
    local model = build({}, { status = "## main\0 M lua/one.lua\0?? two.lua\0" })
    eq({ { "1", "/work/pantry/lua/one.lua" }, { "2", "/work/pantry/two.lua" } }, keys_and_paths(model.changed))
  end)

  t.it("a changed row carries its name, folder and status", function()
    local row = build({}, { status = "## main\0 M lua/one.lua\0" }).changed[1]
    eq({ "one.lua", "lua/", "M" }, { row.name, row.directory, row.status })
  end)

  t.it("a changed row counts the lines it adds and removes, staged and unstaged", function()
    local model = build({}, {
      status = "## main\0MM lua/one.lua\0 M two.lua\0",
      unstaged = "4\t1\tlua/one.lua\0",
      staged = "2\t0\tlua/one.lua\0",
    })
    eq({ 6, 1 }, { model.changed[1].added, model.changed[1].removed })
    eq({ nil, nil }, { model.changed[2].added, model.changed[2].removed })
  end)

  t.it("the work in progress counts every changed file and all their lines, shown or not", function()
    local model = build({ limit = 1 }, {
      status = "## main\0 M one.lua\0 M two.lua\0?? three.lua\0",
      unstaged = "4\t1\tone.lua\0" .. "2\t3\ttwo.lua\0",
      staged = "",
    })
    eq(1, #model.changed)
    eq({ files = 3, added = 6, removed = 4 }, model.work)
  end)

  t.it("no line is counted until git has answered for both the staged and the unstaged lines", function()
    local model = build({}, { status = "## main\0MM one.lua\0", unstaged = "4\t1\tone.lua\0" })
    eq({ nil, { files = 1 } }, { model.changed[1].added, model.work })
  end)

  t.it("untracked files, whose lines git never counts, give the work in progress no line total", function()
    local model = build({}, { status = "## main\0?? one.lua\0", unstaged = "", staged = "" })
    eq({ files = 1 }, model.work)
  end)

  t.it("a file or a commit dated in the future, as a wrong clock gives, has no age", function()
    local model = build({}, {
      status = "## main\0 M one.lua\0",
      commit = "3000\0From the future\n",
      now = 2000,
      mtimes = { ["/work/pantry/one.lua"] = 2500 },
    })
    eq({ nil, { subject = "From the future" } }, { model.changed[1].age, model.header.commit })
  end)

  t.it("each file row tells how long ago its file changed", function()
    local mtimes = { ["/work/pantry/one.lua"] = 1000, ["/work/pantry/two.lua"] = 400 }
    local model = build({}, {
      status = "## main\0 M one.lua\0 D gone.lua\0",
      recent = { "/work/pantry/two.lua" },
      now = 1600,
      mtimes = mtimes,
    })
    eq(
      { 600, false, 1200 },
      vim.tbl_map(function(row)
        return row.age or false
      end, { model.changed[1], model.changed[2], model.recent[1] })
    )
  end)

  t.it("recent files follow the changed files and the keys run on", function()
    local model = build(
      {},
      { status = "## main\0 M one.lua\0", recent = { "/work/pantry/one.lua", "/work/pantry/docs/two.lua" } }
    )
    eq({ { "1", "/work/pantry/one.lua" } }, keys_and_paths(model.changed))
    eq({ { "2", "/work/pantry/docs/two.lua" } }, keys_and_paths(model.recent))
  end)

  t.it("a recent file outside the project is left out", function()
    local model = build(
      {},
      { recent = { "/elsewhere/two.lua", "/work/pantry-old/three.lua", "/work/pantry/four.lua" } }
    )
    eq({ { "1", "/work/pantry/four.lua" } }, keys_and_paths(model.recent))
  end)

  t.it("ignored = false leaves out the recent files git ignores, and shows none before git answers", function()
    local recent = { "/work/pantry/build.log", "/work/pantry/one.lua" }
    eq({}, keys_and_paths(build({ ignored = false }, { recent = recent }).recent))
    local model = build({ ignored = false }, { recent = recent, ignored = { ["/work/pantry/build.log"] = true } })
    eq({ { "1", "/work/pantry/one.lua" } }, keys_and_paths(model.recent))
    model = build({ ignored = true }, { recent = recent, ignored = { ["/work/pantry/build.log"] = true } })
    eq(2, #model.recent)
  end)

  t.it("a recent file that is gone is left out", function()
    local exists = function(path)
      return path ~= "/work/pantry/docs/gone.lua"
    end
    local model = build(
      {},
      { recent = { "/work/pantry/docs/gone.lua", "/work/pantry/docs/here.lua" }, exists = exists }
    )
    eq({ { "1", "/work/pantry/docs/here.lua" } }, keys_and_paths(model.recent))
  end)

  t.it("limit sets how many file rows there are", function()
    local model = build(
      { limit = 2 },
      { status = "## main\0 M one.lua\0", recent = { "/work/pantry/docs/two.lua", "/work/pantry/docs/three.lua" } }
    )
    eq(2, #model.changed + #model.recent)
  end)

  local keys_and_texts = function(section)
    return vim.tbl_map(function(row)
      return { row.key, row.text }
    end, section)
  end

  t.it("open tasks take the keys between the changed and the recent files", function()
    local model = build({}, {
      status = "## main\0 M one.lua\0",
      recent = { "/work/pantry/docs/two.lua" },
      tasks = { name = "TASKS.md", items = { { text = "Write the docs" } } },
    })
    eq({ { "1", "/work/pantry/one.lua" } }, keys_and_paths(model.changed))
    eq({ { "2", "Write the docs" } }, keys_and_texts(model.tasks))
    eq({ { "3", "/work/pantry/docs/two.lua" } }, keys_and_paths(model.recent))
  end)

  t.it("a task row carries its task", function()
    local item = { text = "Write the docs", due = "today", priority = 1, path = "/work/pantry/TASKS.md", line = 2 }
    local row = build({}, { tasks = { name = "TASKS.md", items = { item } } }).tasks[1]
    eq({ item, "Write the docs", "today", 1 }, { row.item, row.text, row.due, row.priority })
  end)

  t.it("the task source gives its title, its name, the open count and what failed", function()
    local items = { { text = "One" }, { text = "Two" }, { text = "Three" }, { text = "Four" } }
    local model = build({}, { tasks = { name = "chores", items = items } })
    eq(3, #model.tasks)
    eq({ title = "Tasks", name = "chores", open = 4 }, model.source)
    model = build({}, { tasks = { name = "chores", problem = "chores printed no JSON" } })
    eq({}, model.tasks)
    eq({ title = "Tasks", name = "chores", open = 0, problem = "chores printed no JSON" }, model.source)
    eq(nil, build({}, {}).source)
  end)

  t.it("tasks = false leaves the tasks out", function()
    local model = build({ tasks = false }, { tasks = { name = "TASKS.md", items = { { text = "One" } } } })
    eq({ {}, nil }, { model.tasks, model.source })
  end)

  t.it("file rows give way so that every row has a key", function()
    local recent = {}
    for index = 1, 12 do
      table.insert(recent, "/work/pantry/docs/" .. index .. ".lua")
    end
    local items = { { text = "One" }, { text = "Two" }, { text = "Three" } }
    local model = build({}, { recent = recent, tasks = { name = "TASKS.md", items = items } })
    eq(6, #model.recent)
    eq("9", model.recent[6].key)
  end)

  t.it("the pins that exist are listed", function()
    local exists = function(path)
      return path == "/work/pantry/README.md"
    end
    local model = build({ pins = { r = "README.md", j = "justfile" } }, { exists = exists })
    eq({ { key = "r", name = "README.md", path = "/work/pantry/README.md" } }, model.pins)
  end)

  t.it("actions are listed in letter order", function()
    local find, grep = function() end, function() end
    local model = build(
      { actions = { g = { desc = "grep", action = grep }, f = { desc = "find", action = find } } },
      {}
    )
    eq({ { key = "f", desc = "find", action = find }, { key = "g", desc = "grep", action = grep } }, model.actions)
  end)

  t.it("tasks past the last key are not listed", function()
    local items = {}
    for index = 1, 12 do
      table.insert(items, { text = "Task " .. index })
    end
    local model = build(
      { tasks = { source = "TASKS.md", limit = 12 } },
      { tasks = { name = "TASKS.md", items = items } }
    )
    eq(9, #model.tasks)
  end)

  t.it("a recent file spelled another way takes the one row of its changed file", function()
    local model = build({}, { status = "## main\0 M one.lua\0", recent = { "/work/pantry/lua/../one.lua" } })
    eq({ { "1", "/work/pantry/one.lua" } }, keys_and_paths(model.changed))
    eq({}, model.recent)
  end)

  t.it("a recent file reached through a symlink takes the one row of its changed file", function()
    local realpath = function(path)
      return (path:gsub("^/var/", "/private/var/"))
    end
    local model = build({}, {
      root = "/private/var/pantry",
      status = "## main\0 M one.lua\0",
      recent = { "/var/pantry/one.lua" },
      realpath = realpath,
    })
    eq({ { "1", "/private/var/pantry/one.lua" } }, keys_and_paths(model.changed))
    eq({}, model.recent)
  end)

  t.it("a recent file counts as inside a project reached through a symlink", function()
    local realpath = function(path)
      return (path:gsub("^/var/", "/private/var/"))
    end
    local model = build({}, { root = "/var/pantry", recent = { "/var/pantry/one.lua" }, realpath = realpath })
    eq({ { "1", "/private/var/pantry/one.lua" } }, keys_and_paths(model.recent))
  end)

  t.it("a file of a project reached through a symlink shows its folder inside the project", function()
    local realpath = function(path)
      return (path:gsub("^/var/", "/private/var/"))
    end
    local model = build({}, { root = "/var/pantry", status = "## main\0 M lua/one.lua\0", realpath = realpath })
    eq("lua/", model.changed[1].directory)
  end)

  t.it("untracked = false leaves untracked files out of the changed files", function()
    local model = build({ untracked = false }, { status = "## main\0 M one.lua\0?? two.lua\0" })
    eq({ { "1", "/work/pantry/one.lua" } }, keys_and_paths(model.changed))
  end)

  t.it("untracked = false leaves untracked files out of the recent files too", function()
    local status = "## main\0?? notes.txt\0"
    local recent = { "/work/pantry/notes.txt", "/work/pantry/one.lua" }

    local model = build({ untracked = false }, { status = status, recent = recent })

    eq({ { "1", "/work/pantry/one.lua" } }, keys_and_paths(model.recent))
  end)
end)
