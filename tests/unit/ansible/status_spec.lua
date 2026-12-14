local t = require("test.testutil")
local events = require("pantry.ansible.core.events")
local status = require("pantry.ansible.present.status")
local eq = t.eq

local make_run = function(id, fields)
  return vim.tbl_extend("force", { id = id, name = "site.yml", mode = "run", started = 1000 }, fields or {})
end

local at_task = function(number, name, failed)
  local state = events.fold(events.new(), { event = "play", tasks = 40 })
  for index = 1, number do
    state = events.fold(state, { event = "task", id = tostring(index), name = name, role = "security", counted = true })
  end
  if failed then
    state = events.fold(state, { event = "result", task = "1", host = "bob", status = "failed" })
  end
  return state
end

local STAGES = {
  make_run(7, { state = events.new() }),
  make_run(7, { state = at_task(12, "security : Install fail2ban") }),
  make_run(7, { state = events.new(), waiting = true }),
  make_run(7, { state = at_task(13, "security : Copy custom fail2ban configuration files", true) }),
  make_run(7, {
    state = { summary = { ok = 2, failed = 1, unreachable = 0 } },
    result = "failed",
    exit = 2,
    duration = 278,
  }),
}

local each_stage = function(width)
  return vim.tbl_map(function(run)
    return status.text({ run }, nil, 1278, width)
  end, STAGES)
end

t.describe("ansible status", function()
  t.it("a roomy segment names the run and its stage", function()
    eq({
      "ansible #7 site.yml  starting",
      "ansible #7 site.yml  12/40 Install fail2ban",
      "ansible #7 site.yml  password needed",
      "ansible #7 site.yml  13/40 Copy custom fail2ban configuration files  !1 failed",
      "ansible #7 site.yml  failed  2 ok  1 failed  04:38",
    }, each_stage(80))
  end)

  t.it("a small width gets the short form, failures first", function()
    eq({
      "#7 site.yml starting",
      "#7 12/40 Install fail2ban",
      "#7 password needed",
      "#7 !1 failed 13/40 Copy cust…",
      "#7 failed 2 ok 1 failed 04:38",
    }, each_stage(29))
  end)

  t.it("another active run adds +1, with room kept for it before the task is cut", function()
    local runs = { make_run(7, { state = at_task(12, "Install fail2ban") }), make_run(8, { waiting = true }) }

    eq({ "#8 password needed +1", "#8 input +1" }, {
      status.text(runs, 7, 1010, 30),
      status.text(runs, 7, 1010, 12),
    })
  end)

  t.it("the run selected in the view comes before an earlier one", function()
    local runs = { make_run(7, { state = events.new() }), make_run(8, { state = at_task(12, "Install fail2ban") }) }

    eq("ansible #8 site.yml  12/40 Install fail2ban +1", status.text(runs, 8, 1010))
  end)

  t.it("the final segment stays five seconds after the last run ends, then the segment is empty", function()
    local runs = { make_run(7, { result = "done", exit = 0, duration = 10, state = events.new() }) }

    eq({ "ansible #7 site.yml  done · exit 0  00:10", "" }, {
      status.text(runs, nil, 1014),
      status.text(runs, nil, 1016),
    })
  end)

  t.it("a dry run says so in the segment", function()
    local run = make_run(7, { mode = "check", state = events.new() })

    eq({ "ansible #7 site.yml dry run  starting", "#7 dry site.yml starting" }, {
      status.text({ run }, nil, 1000),
      status.text({ run }, nil, 1000, 30),
    })
  end)
end)
