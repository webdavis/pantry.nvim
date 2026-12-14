local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools.adapters.cli")
end

local writer = function()
  local lines = {}
  return lines, function(line)
    lines[#lines + 1] = line
  end
end

t.describe("keytools cli adapter", function()
  t.it("prints one line per finding with its source and returns the number printed", function()
    local cli = make_sut()
    local lines, write = writer()

    local count = cli.print({
      { check = "clash", mode = "n", keys = "gx", source = "/p/b.lua:7", message = "gx was set twice" },
    }, { "clash" }, write)

    t.eq({ 1, { "/p/b.lua:7: clash: n gx: gx was set twice" } }, { count, lines })
  end)

  t.it("prints only the findings of the checks it is given", function()
    local cli = make_sut()
    local lines, write = writer()

    local count = cli.print({
      { check = "wait", mode = "n", keys = "g", source = "/p/a.lua", message = "g waits" },
      { check = "clash", mode = "n", keys = "gx", source = "/p/b.lua:7", message = "gx was set twice" },
    }, { "clash" }, write)

    t.eq({ 1, { "/p/b.lua:7: clash: n gx: gx was set twice" } }, { count, lines })
  end)

  t.it("writes a dash for a finding whose source is not known", function()
    local cli = make_sut()
    local lines, write = writer()

    cli.print({ { check = "wait", mode = "n", keys = "g", message = "g waits" } }, { "wait" }, write)

    t.eq({ "-: wait: n g: g waits" }, lines)
  end)
end)
