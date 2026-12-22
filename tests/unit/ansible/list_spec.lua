local t = require("test.testutil")
local events = require("pantry.ansible.core.events")
local list = require("pantry.ansible.present.list")
local text = require("pantry.ansible.present.text")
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
  t.it("the heading shows position in history, then a blank line", function()
    local going = { make_run(3), make_run(2, { result = "done", exit = 0, duration = 4 }) }
    local done = { make_run(2, { result = "done", exit = 0, duration = 4 }) }

    eq({
      { " Runs                   1/2 ", "" },
      { " Runs                   1/1 ", "" },
    }, {
      vim.tbl_map(text.plain, vim.list_slice(list.lines(going, 28, 1010, going[1]), 1, 2)),
      vim.tbl_map(text.plain, vim.list_slice(list.lines(done, 28, 1010, done[1]), 1, 2)),
    })
  end)

  t.it("each run takes two lines: its number and playbook, then where it is and its time", function()
    local runs = {
      make_run(9, { state = at_task(12, 40) }),
      make_run(8, { waiting = true }),
      make_run(7, { stopping = true }),
      make_run(6, { mode = "check", result = "done", exit = 0, duration = 61 }),
      make_run(5, { result = "failed", exit = 2, duration = 5 }),
      make_run(4, { name = "a-very-long-playbook-name.yml", mode = "check" }),
    }

    local lines = vim.tbl_map(text.plain, vim.list_slice(list.lines(runs, 24, 1010, runs[1]), 3))

    eq({
      " › #9 site.yml",
      "   running 12/40  00:10 ",
      "   #8 site.yml",
      "   password       00:10 ",
      "   #7 site.yml",
      "   stopping       00:10 ",
      "   #6 site.yml  dry run ",
      "   done           01:01 ",
      "   #5 site.yml",
      "   failed         00:05 ",
      "   #4 a-very-…  dry run ",
      "   starting       00:10 ",
    }, lines)
  end)

  t.it("the state is in the colour of how the run goes", function()
    local lines = list.lines({ make_run(5, { result = "failed", exit = 2, duration = 5 }) }, 24, 1010)

    eq({ "failed", "PantryAnsibleFailed" }, lines[4][2])
  end)

  t.it("a line maps to its run and a run to its first line", function()
    eq(
      { nil, nil, 1, 1, 2, 2, 3 },
      { list.run_at(1), list.run_at(2), list.run_at(3), list.run_at(4), list.run_at(5), list.run_at(6), list.run_at(7) }
    )
    eq({ 3, 5, 7 }, { list.line_of(1), list.line_of(2), list.line_of(3) })
  end)
end)
