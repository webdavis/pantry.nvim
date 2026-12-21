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

  t.it("passes the number of days to the unused report", function()
    local cli = make_sut()
    local lines, write = writer()
    local reports = {
      unused = function(days)
        return { { plugin = "oil", days = days } }
      end,
    }

    t.eq({ true, { '[{"days":7,"plugin":"oil"}]' } }, { cli.print(reports, "unused", write, 7), lines })
  end)

  t.it("prints the config check's rows and says it worked", function()
    local cli = make_sut()
    local lines, write = writer()
    local reports = {
      config_check = function()
        return { { plugin = "mini", message = "has no setup hook or setup file" } }
      end,
    }

    t.eq(
      { true, { '[{"message":"has no setup hook or setup file","plugin":"mini"}]' } },
      { cli.print(reports, "config_check", write), lines }
    )
  end)

  t.it("prints the pending updates as one line of JSON and says it worked", function()
    local cli = make_sut()
    local lines, write = writer()
    local pending = function()
      return { { plugin = "oil", commits = 1 } }
    end

    t.eq({ true, { '[{"commits":1,"plugin":"oil"}]' } }, { cli.print({ pending = pending }, "pending", write), lines })
  end)

  t.it("prints a held plugin's health row as information and says it worked", function()
    local cli = make_sut()
    local lines, write = writer()
    local held = { plugin = "oil", field = "hold", message = "is held at abc: x", info = true }

    local ok = cli.print({
      health = function()
        return { held }
      end,
    }, "health", write)

    t.eq({ true, { '[{"field":"hold","info":true,"message":"is held at abc: x","plugin":"oil"}]' } }, { ok, lines })
  end)

  t.it("refuses an action that changes plugins or has no such name, and says it failed", function()
    local cli = make_sut()
    local lines, write = writer()

    local results = { cli.print(actions, "update", write), cli.print(actions, "nope", write) }

    t.eq({
      { false, false },
      {
        '{"error":"update is not one of bisect_bad, bisect_good, bisect_reset, bisect_start, build, check, clean, config_check, health, keep, list, log, pending, restore, size, times, try_clean, undo, unused, use_local, use_remote"}',
        '{"error":"nope is not one of bisect_bad, bisect_good, bisect_reset, bisect_start, build, check, clean, config_check, health, keep, list, log, pending, restore, size, times, try_clean, undo, unused, use_local, use_remote"}',
      },
    }, { results, lines })
  end)
end)
