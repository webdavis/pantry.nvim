local t = require("test.testutil")
local events = require("pantry.ansible.core.events")
local list = require("pantry.ansible.present.list")
local eq = t.eq

local make_run = function(id, fields)
  return vim.tbl_extend("force", { id = id, name = "site.yml", mode = "run", started = 1000 }, fields or {})
end

local at_task = function(number, plan)
  local state = events.fold(events.new(), { event = "play", tasks = plan })
  for index = 1, number do
    state = events.fold(state, { event = "task", id = tostring(index), name = "Task", counted = true })
  end
  return state
end

t.describe("ansible list of runs", function()
  t.it("the first line counts the active and the finished runs", function()
    local runs = { make_run(3), make_run(2, { result = "done", exit = 0 }), make_run(1, { result = "lost" }) }

    eq(" 1 active  2 finished", list.lines(runs, 30)[1])
  end)

  t.it("each row names its run and says where it is in a few words", function()
    local runs = {
      make_run(9, { state = at_task(12, 40) }),
      make_run(8, { waiting = true }),
      make_run(7, { stopping = true }),
      make_run(6, { mode = "check", result = "done", exit = 0 }),
      make_run(5, { result = "failed", exit = 2 }),
      make_run(4, { name = "a-very-long-playbook-name.yml" }),
    }

    local lines = list.lines(runs, 24)

    eq({
      " #9 site.yml       12/40",
      " #8 site.yml    password",
      " #7 site.yml    stopping",
      " #6 site.yml  check done",
      " #5 site.yml      failed",
      " #4 a-very-lon… starting",
    }, vim.list_slice(lines, 2))
  end)
end)
