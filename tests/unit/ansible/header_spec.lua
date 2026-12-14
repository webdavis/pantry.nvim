local t = require("test.testutil")
local events = require("pantry.ansible.core.events")
local header = require("pantry.ansible.present.header")
local eq = t.eq

local make_run = function(fields)
  return vim.tbl_extend("force", { id = 7, name = "site.yml", mode = "run", started = 1000 }, fields or {})
end

local live = function(list)
  local state = events.new()
  for _, event in ipairs(list) do
    state = events.fold(state, event)
  end
  return state
end

local at_task_12 = function(extra)
  local list = { { event = "play", name = "Configure Homelab", tasks = 40 } }
  for _ = 1, 11 do
    list[#list + 1] = { event = "task", id = "old", name = "Earlier", counted = true }
  end
  list[#list + 1] = { event = "task", id = "t", name = "security : Install fail2ban", counted = true }
  return vim.list_extend(list, extra)
end

t.describe("ansible run view header", function()
  t.it("a run that just started shows its number, playbook, mode and time, then Starting", function()
    local lines = header.lines(make_run(), 1134, 60)

    eq({ "  #7  site.yml  run  02:14", "  Starting", "" }, lines)
  end)

  t.it("an ended run keeps its own time and says how it ended on the right", function()
    local run = make_run({ mode = "check", result = "failed", exit = 2, duration = 61 })

    local lines = header.lines(run, 5000, 50)

    eq("  #7  site.yml  dry run  01:01     failed · exit 2", lines[1])
  end)

  t.it("a run being stopped says stopping until it ends", function()
    local lines = header.lines(make_run({ stopping = true }), 1001, 46)

    eq("  #7  site.yml  run  00:01            stopping", lines[1])
  end)

  t.it("a run that waits for a password says input needed", function()
    local lines = header.lines(make_run({ waiting = true }), 1001, 60)

    eq({
      "  #7  site.yml  run  00:01                      input needed",
      "  Waiting for a password",
      "",
    }, lines)
  end)

  t.it("a narrow view uses single spaces and drops what does not fit on the right", function()
    local lines = header.lines(make_run({ waiting = true }), 1001, 30)

    eq({ " #7 site.yml run 00:01", " Waiting for a password", "" }, lines)
  end)

  t.it("a live run shows its play, task n of m and the hosts of that task", function()
    local list = at_task_12({
      { event = "running", task = "t", host = "bob" },
      { event = "running", task = "t", host = "mouse" },
      { event = "running", task = "t", host = "yoshimo" },
      { event = "result", task = "t", host = "mouse", status = "changed" },
      { event = "result", task = "t", host = "yoshimo", status = "ok" },
    })

    local lines = header.lines(make_run({ state = live(list) }), 1134, 76)

    eq({
      "  #7  site.yml  run  02:14                                 Configure Homelab",
      "  12/40  security : Install fail2ban",
      "  1 running  1 ok  1 changed  0 failed  0 skipped",
    }, lines)
  end)

  t.it("a narrow view drops the play and the counts that are zero", function()
    local list = at_task_12({ { event = "running", task = "t", host = "bob" } })

    local lines = header.lines(make_run({ state = live(list) }), 1134, 43)

    eq({ " #7 site.yml run 02:14", " 12/40 security : Install fail2ban", " 1 running" }, lines)
  end)

  t.it("a host that failed earlier comes first in the counts line, so it is never clipped", function()
    local list = {
      { event = "task", id = "a", name = "Install", counted = true },
      { event = "result", task = "a", host = "bob", status = "failed" },
      { event = "task", id = "b", name = "Copy", counted = true },
    }

    local lines = header.lines(make_run({ state = live(list) }), 1001, 60)

    eq("  !1 failed  0 running  0 ok  0 changed  0 failed  0 skipped", lines[3])
  end)

  t.it("a task past the plan shows its number only, and a task outside the count shows its name only", function()
    local past = live({ { event = "play", tasks = 1 }, { event = "task", id = "a", name = "One", counted = true } })
    past = events.fold(past, { event = "task", id = "b", name = "Included", counted = true })
    local facts = live({ { event = "task", id = "a", name = "Gathering Facts", counted = false } })

    local lines = {
      header.lines(make_run({ state = past }), 1001, 60)[2],
      header.lines(make_run({ state = facts }), 1001, 60)[2],
    }

    eq({ "  task 2  Included", "  Gathering Facts" }, lines)
  end)

  t.it("without the callback the view says terminal only", function()
    local lines = header.lines(make_run({ terminal_only = true }), 1001, 60)

    eq({ "  Terminal only", "" }, { lines[2], lines[3] })
  end)

  t.it("an ended run counts its hosts from the recap, or says no recap", function()
    local recap = live({
      { event = "start" },
      { event = "stats", hosts = { bob = { failures = 1, unreachable = 0 }, pi = { failures = 0, unreachable = 0 } } },
    })
    local ended = { result = "failed", exit = 2, duration = 5 }

    local lines = {
      header.lines(make_run(vim.tbl_extend("force", ended, { state = recap })), 2000, 60)[3],
      header.lines(make_run(vim.tbl_extend("force", ended, { state = live({ { event = "start" } }) })), 2000, 60)[3],
    }

    eq({ "  1 ok  1 failed", "  no recap" }, lines)
  end)

  t.it("the legend names the keys of the focused pane and drops rerun, then stop, when narrow", function()
    local legends = {
      header.legend(64, "output", true),
      header.legend(43, "output", false),
      header.legend(43, "list", false),
    }

    eq({
      "  i type  ^\\^N normal  tab runs  x stop  r rerun  q hide",
      " i type  ^\\^N normal  l runs  q hide",
      " j/k pick  l output  x stop  q hide",
    }, legends)
  end)
end)
