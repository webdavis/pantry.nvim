local t = require("test.testutil")
local eq = t.eq

t.describe("foyer source", function()
  local answer = function(result, map)
    return require("pantry.foyer.source").answer("chores", result, map, "/repo")
  end

  local printed = function(stdout)
    return { code = 0, stdout = stdout, stderr = "" }
  end

  t.it("a command that prints a JSON list of tasks needs nothing else", function()
    local stdout = '[{"text": "Fix the exit", "due": "today", "priority": 1, "path": "TASKS.md", "line": 3}]'
    eq({
      name = "chores",
      items = { { text = "Fix the exit", due = "today", priority = 1, path = "TASKS.md", line = 3 } },
    }, answer(printed(stdout)))
  end)

  t.it("map turns other JSON into tasks, and is given the project folder", function()
    local stdout = '{"tasks": [{"title": "Fix the exit", "when": "today"}]}'
    local map = function(data, root)
      return vim.tbl_map(function(task)
        return { text = task.title, due = task.when, path = root .. "/TASKS.md" }
      end, data.tasks)
    end
    eq({ { text = "Fix the exit", due = "today", path = "/repo/TASKS.md" } }, answer(printed(stdout), map).items)
  end)

  t.it("map receives decoded JSON false rather than the text false", function()
    local received
    local map = function(data)
      received = data
      return {}
    end

    answer(printed("false"), map)

    eq(false, received)
  end)

  t.it("map is given the output as text when it is not JSON", function()
    local map = function(data)
      return vim.tbl_map(function(line)
        return { text = line }
      end, vim.split(vim.trim(data), "\n"))
    end
    eq(
      { { text = "Fix the exit" }, { text = "Review the jars" } },
      answer(printed("Fix the exit\nReview the jars\n"), map).items
    )
  end)

  t.it("a command that fails is named with its exit code and the first line it wrote to stderr", function()
    eq({
      name = "chores",
      problem = "chores failed with exit code 2: no such project",
    }, answer({ code = 2, stdout = "", stderr = "no such project\nsee --help\n" }))
    eq("chores failed with exit code 1", answer({ code = 1, stdout = "", stderr = "" }).problem)
  end)

  t.it("a command that cannot start says so", function()
    eq({
      name = "chores",
      problem = "could not run chores: ENOENT: no such file or directory",
    }, answer({ error = "ENOENT: no such file or directory" }))
  end)

  t.it("output that is not JSON, with no map to read it, says so", function()
    eq({ name = "chores", problem = "chores printed no JSON" }, answer(printed("Fix the exit\n")))
  end)

  t.it("a map that raises an error says so with its message", function()
    local map = function(data)
      return data.tasks.list
    end
    local problem = answer(printed("[]"), map).problem
    eq(true, problem:match("^map failed: .*attempt to index field 'tasks'") ~= nil)
    eq(
      "map failed: table",
      answer(printed("[]"), function()
        error({ "not a string" })
      end).problem:sub(1, #"map failed: table")
    )
  end)

  t.it("a result that is not a list of tasks with text says so", function()
    eq("chores gave no task list", answer(printed('{"text": "Fix the exit"}')).problem)
    eq("task 2 from chores has no text", answer(printed('[{"text": "Fix the exit"}, {"title": "Review"}]')).problem)
    eq("map gave no task list", answer(printed("[]"), function() end).problem)
    eq(
      "task 1 from map has no text",
      answer(printed("[]"), function()
        return { "Fix the exit" }
      end).problem
    )
    eq({ name = "chores", items = {} }, answer(printed("[]")))
  end)

  local load = function(tasks, tools)
    local answers = {}
    require("pantry.foyer.source").load(tasks, "/repo", tools, function(answer)
      table.insert(answers, answer)
    end)
    return answers
  end

  t.it("a source that is text names a task file, read from the project folder", function()
    local read = function(path)
      return path == "/repo/TASKS.md" and { "# Tasks", "- [x] Done", "- [ ] Fix the exit" } or nil
    end
    eq({
      { name = "TASKS.md", items = { { text = "Fix the exit", path = "/repo/TASKS.md", line = 3 } } },
    }, load({ source = "TASKS.md" }, { read = read }))
  end)

  local runner = function(result)
    local fake = { runs = {} }
    fake.run = function(argv, cwd, done)
      table.insert(fake.runs, { argv, cwd })
      fake.finish = function()
        done(result)
      end
    end
    return fake
  end

  t.it("a command runs in the project folder and its tasks arrive when it finishes", function()
    local fake = runner(printed('[{"text": "Fix the exit"}]'))
    local answers = load({ source = { "/usr/local/bin/chores", "list", "--json" } }, fake)
    eq({ { { "/usr/local/bin/chores", "list", "--json" }, "/repo" } }, fake.runs)
    eq({}, answers)
    fake.finish()
    eq({ { name = "chores", items = { { text = "Fix the exit" } } } }, answers)
  end)

  t.it("a source can be a function that is given the project folder", function()
    local fake = runner(printed("[]"))
    load({
      source = function(root)
        return { "chores", "list", "--project", root }
      end,
    }, fake)
    eq({ { { "chores", "list", "--project", "/repo" }, "/repo" } }, fake.runs)
  end)

  t.it("a source function cannot leave a hole in its command arguments", function()
    local fake = runner(printed("[]"))
    local source = function()
      return { "chores", "list", [4] = "--json" }
    end

    local answers = load({ source = source }, fake)

    eq({ { name = "source", problem = "source gave no file or argv" } }, answers)
    eq({}, fake.runs)
  end)

  t.it("a source function that raises an error, or gives no file or argv, says so", function()
    local fake = runner(printed("[]"))
    local raised = load({
      source = function()
        error("no project here", 0)
      end,
    }, fake)
    eq({ { name = "source", problem = "source failed: no project here" } }, raised)
    eq(
      { { name = "source", problem = "source gave no file or argv" } },
      load({
        source = function()
          return 42
        end,
      }, fake)
    )
    eq({}, fake.runs)
  end)

  t.it(
    "a task opens its path at its line, a relative path from the project folder, and no path opens nothing",
    function()
      local opened = {}
      local tools = {
        open = function(path, line)
          table.insert(opened, { path, line })
        end,
      }
      local open = require("pantry.foyer.source").open
      open({ text = "Fix the exit", path = "/repo/TASKS.md", line = 3 }, "/repo", tools)
      open({ text = "Review", path = "docs/review.md" }, "/repo", tools)
      open({ text = "Call back" }, "/repo", tools)
      eq({ { "/repo/TASKS.md", 3 }, { "/repo/docs/review.md" } }, opened)
    end
  )

  t.it("a task file can have an absolute path or one from the home folder", function()
    local read = function(path)
      return { "- [ ] From " .. path }
    end
    eq("From /notes/TODO.md", load({ source = "/notes/TODO.md" }, { read = read })[1].items[1].text)
    eq("From " .. vim.env.HOME .. "/TODO.md", load({ source = "~/TODO.md" }, { read = read })[1].items[1].text)
  end)

  t.it("a source function can give a task file, and nil for no tasks card", function()
    local read = function()
      return { "- [ ] Fix the exit" }
    end
    local file = function(root)
      return root == "/repo" and "TODO.md" or nil
    end
    eq("TODO.md", load({ source = file }, { read = read })[1].name)
    eq({ nil }, load({ source = function() end }, { read = read }))
  end)

  t.it("map with a task file says that map reads only the output of a command", function()
    local map = function() end
    eq({
      { name = "TASKS.md", problem = "map reads only the output of a command" },
    }, load({ source = "TASKS.md", map = map }, { read = function() end }))
  end)

  t.it("a task field of the wrong kind is named in the error", function()
    local outputs = {
      '[{"text": "Fix", "due": 3}]',
      '[{"text": "Fix", "priority": true}]',
      '[{"text": "Fix", "path": 7}]',
      '[{"text": "Fix", "line": 0}]',
    }

    local problems = vim.tbl_map(function(output)
      return answer(printed(output)).problem
    end, outputs)

    eq({
      "task 1 from chores has a bad due",
      "task 1 from chores has a bad priority",
      "task 1 from chores has a bad path",
      "task 1 from chores has a bad line",
    }, problems)
  end)

  t.it("multiline text and due dates are shown on one line", function()
    local result = printed('[{"text": "Fix\\nthe exit", "due": "to\\nday"}]')

    local items = answer(result).items

    eq({ { text = "Fix the exit", due = "to day" } }, items)
  end)

  t.it("a multiline priority is shown on one line", function()
    local result = printed('[{"text": "Fix the exit", "priority": "very\\r\\n  high"}]')

    local task = answer(result).items[1]

    eq("very high", task.priority)
  end)
end)
