local t = require("test.testutil")
local copies = require("pantry.clipboard.state")
local eq = t.eq

local make_sut = function(kind, value)
  return {
    state = {
      [kind] = function()
        return value
      end,
    },
  }
end

t.describe("clipboard state", function()
  t.it("command copies the last command, or says there is none", function()
    local defined, empty = make_sut("command", "set number"), make_sut("command", "")

    local command = copies.command.text(defined)
    local missing = { copies.command.text(empty) }

    eq("set number", command)
    eq({ nil, "no command yet" }, missing)
  end)

  t.it("search copies the last search pattern, or says there is none", function()
    local defined, empty = make_sut("search", [[\<jar\>]]), make_sut("search", "")

    local search = copies.search.text(defined)
    local missing = { copies.search.text(empty) }

    eq([[\<jar\>]], search)
    eq({ nil, "no search yet" }, missing)
  end)

  t.it("cwd copies the working directory", function()
    local ctx = make_sut("cwd", "/work/jars")

    local cwd = copies.cwd.text(ctx)

    eq("/work/jars", cwd)
  end)
end)
