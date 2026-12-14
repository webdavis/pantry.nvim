local t = require("test.testutil")
local header = require("pantry.ansible.present.header")
local eq = t.eq

local make_run = function(fields)
  return vim.tbl_extend("force", { id = 7, name = "site.yml", mode = "run", started = 1000 }, fields or {})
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
end)
