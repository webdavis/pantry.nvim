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

  t.it("restores, prints every row as one line of JSON and says whether all of it worked", function()
    local cli = make_sut()
    local lines, write = writer()
    local restoring = {
      bootstrap = function()
        return { { plugin = "nvim-mcp", message = "is not installed" } }, false
      end,
    }

    local ok = cli.print(restoring, "restore", write)

    t.eq({ false, { '[{"message":"is not installed","plugin":"nvim-mcp"}]' } }, { ok, lines })
  end)

  t.it("switches a plugin to a local folder and back, printing each row", function()
    local cli = make_sut()
    local lines, write = writer()
    local switching = {
      use_local = function(name, dir)
        return { { plugin = name, ["local"] = dir } }
      end,
      use_remote = function(name)
        return { { plugin = name } }
      end,
    }

    local results = {
      cli.print(switching, "use_local", write, "oil", "/code/oil"),
      cli.print(switching, "use_remote", write, "oil"),
    }

    t.eq({ { true, true }, { '[{"local":"/code/oil","plugin":"oil"}]', '[{"plugin":"oil"}]' } }, { results, lines })
  end)

  t.it("undoes the named plugin's update, prints its rows as one line of JSON and says whether it worked", function()
    local cli = make_sut()
    local lines, write = writer()
    local undoing = {
      undo = function(name)
        return { { plugin = name, from = "ccc", to = "aaa", restart = true } }
      end,
    }

    local ok = cli.print(undoing, "undo", write, "oil")

    t.eq({ true, { '[{"from":"ccc","plugin":"oil","restart":true,"to":"aaa"}]' } }, { ok, lines })
  end)

  t.it("checks the named plugin, prints its row and fails when it does not load", function()
    local cli = make_sut()
    local lines, write = writer()
    local checking = {
      check = function(names)
        return { { plugin = names[1], message = "boom", undo = true } }
      end,
    }

    local ok = cli.print(checking, "check", write, "oil")

    t.eq({ false, { '[{"message":"boom","plugin":"oil","undo":true}]' } }, { ok, lines })
  end)

  t.it("says a change worked when its only message row is information", function()
    local cli = make_sut()
    local _, write = writer()
    local cleaning = {
      clean = function()
        return { { plugin = "old" }, { plugin = "oil", message = "note", info = true } }
      end,
    }

    t.eq(true, cli.print(cleaning, "clean", write))
  end)

  t.it("cleans, prints every row as one line of JSON and fails when a row failed", function()
    local cli = make_sut()
    local lines, write = writer()
    local cleaning = {
      clean = function()
        return { { plugin = "old" }, { plugin = "all plugins", message = "boom" } }
      end,
    }

    local ok = cli.print(cleaning, "clean", write)

    t.eq({ false, { '[{"plugin":"old"},{"message":"boom","plugin":"all plugins"}]' } }, { ok, lines })
  end)

  t.it("runs the builds that are due, prints their rows and fails when one failed", function()
    local cli = make_sut()
    local lines, write = writer()
    local building = {
      build_due = function()
        return { { plugin = "blink.nvim", build = "cargo: not found", message = "its build step failed" } }
      end,
    }

    local ok = cli.print(building, "build", write)

    t.eq(
      { false, { '[{"build":"cargo: not found","message":"its build step failed","plugin":"blink.nvim"}]' } },
      { ok, lines }
    )
  end)
end)
