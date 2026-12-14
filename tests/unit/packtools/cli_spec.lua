local t = require("test.testutil")

local make_sut = function()
  return require("pantry.packtools.adapters.cli")
end

local writer = function()
  local lines = {}
  return lines, function(line)
    lines[#lines + 1] = line
  end
end

local actions = {
  times = function()
    return { { plugin = "oil", ms = 1.5, why = "startup" } }
  end,
  update = function()
    error("must not run")
  end,
}

t.describe("packtools cli adapter", function()
  t.it("prints a read-only action's data as one line of JSON and says it worked", function()
    local cli = make_sut()
    local lines, write = writer()

    local ok = cli.print(actions, "times", write)

    t.eq({ true, { '[{"ms":1.5,"plugin":"oil","why":"startup"}]' } }, { ok, lines })
  end)

  t.it("refuses an action that changes plugins or has no such name, and says it failed", function()
    local cli = make_sut()
    local lines, write = writer()

    local results = { cli.print(actions, "update", write), cli.print(actions, "nope", write) }

    t.eq({
      { false, false },
      {
        '{"error":"update is not one of health, list, log, times"}',
        '{"error":"nope is not one of health, list, log, times"}',
      },
    }, { results, lines })
  end)
end)
