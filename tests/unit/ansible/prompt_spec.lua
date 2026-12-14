local t = require("test.testutil")
local prompt = require("pantry.ansible.core.prompt")
local eq = t.eq

local make_moment = function(fields)
  return vim.tbl_extend("force", { asks = true, before_play = true, quiet = true }, fields)
end

t.describe("ansible password prompt", function()
  t.it("a password asked before the first play opens the view when you typed nothing since the launch", function()
    eq("open", prompt.decide(make_moment({})))
  end)

  t.it("a password asked after you typed, or after the first play, only sends the notice", function()
    eq({ "notify", "notify" }, {
      prompt.decide(make_moment({ quiet = false })),
      prompt.decide(make_moment({ before_play = false })),
    })
  end)

  t.it("the view shows the run already, or another run, so only a notice or nothing", function()
    eq({ nil, "notify" }, {
      prompt.decide(make_moment({ shown = "this" })),
      prompt.decide(make_moment({ shown = "other" })),
    })
  end)

  t.it("a run that already waits says nothing again", function()
    eq(nil, prompt.decide(make_moment({ asks = false })))
  end)
end)
