local t = require("test.testutil")
local events = require("pantry.ansible.core.events")
local eq = t.eq

local fold = function(list)
  local state = events.new()
  for _, event in ipairs(list) do
    state = events.fold(state, event)
  end
  return state
end

local task = function(id, name, counted)
  return { event = "task", id = id, name = name, path = "/lab/site.yml", line = 4, counted = counted ~= false }
end

local result = function(id, host, status, fields)
  return vim.tbl_extend("force", { event = "result", task = id, host = host, status = status }, fields or {})
end

t.describe("ansible events", function()
  t.it("a run with no event yet has no callback, play or task", function()
    local state = events.new()

    eq({ false, nil, nil }, { state.callback, state.play, events.task(state) })
  end)

  t.it("each counted task takes the next number in its play", function()
    local state = fold({
      { event = "start" },
      { event = "play", name = "Configure", tasks = 40 },
      task("a", "Gathering Facts", false),
      task("b", "Install fail2ban"),
      task("c", "Copy config"),
    })

    eq({ true, "Configure", 40 }, { state.callback, state.play, state.plan })
    eq({ name = "Copy config", number = 2, path = "/lab/site.yml", line = 4 }, {
      name = events.task(state).name,
      number = events.task(state).number,
      path = events.task(state).path,
      line = events.task(state).line,
    })
  end)

  t.it("a new play starts its numbers again", function()
    local state = fold({
      { event = "play", name = "One", tasks = 1 },
      task("a", "First"),
      { event = "play", name = "Two", tasks = 2 },
      task("b", "Second"),
    })

    eq({ "Two", 1 }, { state.play, events.task(state).number })
  end)

  t.it("the host counts are for the current task: started hosts run until their result comes", function()
    local state = fold({
      task("a", "Install"),
      { event = "running", task = "a", host = "bob" },
      { event = "running", task = "a", host = "mouse" },
      { event = "running", task = "a", host = "yoshimo" },
      result("a", "mouse", "changed"),
      result("a", "yoshimo", "ok"),
    })

    eq({ running = 1, ok = 1, changed = 1, failed = 0, skipped = 0, unreachable = 0 }, events.counts(state))
  end)

  t.it("a failed host is remembered across tasks, but an ignored failure is not", function()
    local state = fold({
      task("a", "Install"),
      result("a", "bob", "failed"),
      result("a", "mouse", "failed", { ignored = true }),
      task("b", "Copy"),
      result("b", "yoshimo", "unreachable"),
    })

    eq({ "bob", "yoshimo" }, events.failed_hosts(state))
  end)

  t.it("the recap counts hosts and names each one's outcome: failed, unreachable, or ok when neither", function()
    local state = fold({
      {
        event = "stats",
        hosts = {
          bob = { ok = 3, changed = 1, failures = 1, unreachable = 0 },
          mouse = { ok = 4, changed = 2, failures = 0, unreachable = 0 },
          yoshimo = { ok = 4, changed = 0, failures = 0, unreachable = 0 },
          pi = { ok = 0, changed = 0, failures = 0, unreachable = 1 },
        },
      },
    })

    eq({
      ok = 2,
      failed = 1,
      unreachable = 1,
      hosts = { bob = "failed", mouse = "ok", yoshimo = "ok", pi = "unreachable" },
    }, state.summary)
  end)

  t.it("a result keeps its time, message and diff for the task", function()
    local state = fold({
      task("a", "Copy"),
      result("a", "bob", "changed", { duration = 1.5, msg = "copied", diff = { { before = "a", after = "b" } } }),
    })

    eq({ status = "changed", duration = 1.5, msg = "copied", diff = { { before = "a", after = "b" } } }, {
      status = state.tasks.a.hosts.bob.status,
      duration = state.tasks.a.hosts.bob.duration,
      msg = state.tasks.a.hosts.bob.msg,
      diff = state.tasks.a.hosts.bob.diff,
    })
  end)
end)
