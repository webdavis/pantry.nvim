local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools.checks.clash")
end

t.describe("keytools clash check", function()
  t.it("finds keys set from two sources, naming both in the order they ran", function()
    local clash = make_sut()

    local findings = clash.findings({
      { mode = "n", keys = "<Space>f", source = "/p/a.lua:3" },
      { mode = "x", keys = "<Space>f", source = "/p/c.lua:1" },
      { mode = "n", keys = "<Space>f", source = "/p/b.lua:7" },
    })

    t.eq({
      {
        check = "clash",
        mode = "n",
        keys = "<Space>f",
        source = "/p/b.lua:7",
        message = "<Space>f was set by /p/a.lua:3, then by /p/b.lua:7",
      },
    }, findings)
  end)

  t.it("finds no clash when the same source sets a key again", function()
    local clash = make_sut()

    local findings = clash.findings({
      { mode = "n", keys = "gx", source = "/p/a.lua:3" },
      { mode = "n", keys = "gx", source = "/p/a.lua:3" },
    })

    t.eq({}, findings)
  end)
end)
