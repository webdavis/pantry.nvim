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

t.describe("packtools cli adapter changing plugins", function()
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
