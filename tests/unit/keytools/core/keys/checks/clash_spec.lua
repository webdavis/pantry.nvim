local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools.core.keys.checks.clash")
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

  t.it("finds no clash on a key the allow list names", function()
    local clash = make_sut()

    local findings = clash.findings({
      { mode = "n", keys = "<Space>x", source = "/p/a.lua:3" },
      { mode = "n", keys = "<Space>x", source = "/p/b.lua:7" },
      { mode = "n", keys = "<Space>y", source = "/p/a.lua:4" },
      { mode = "n", keys = "<Space>y", source = "/p/b.lua:8" },
    }, { ["<Space>x"] = true })

    t.eq(
      { "<Space>y" },
      vim.tbl_map(function(finding)
        return finding.keys
      end, findings)
    )
  end)

  t.it("keeps a file-local key apart from the same key in another buffer and the global key", function()
    local clash = make_sut()

    local findings = clash.findings({
      { mode = "n", keys = "gx", source = "/p/a.lua:3" },
      { mode = "n", keys = "gx", buffer = 4, source = "/p/b.lua:1" },
      { mode = "n", keys = "gx", buffer = 5, source = "/p/c.lua:1" },
    })

    t.eq({}, findings)
  end)

  t.it(
    "compares only the files when a source has no line, so the seed's file setting a key again is no clash",
    function()
      local clash = make_sut()

      local findings = clash.findings({
        { mode = "n", keys = "gx", source = "/p/a.lua" },
        { mode = "n", keys = "gx", source = "/p/a.lua:9" },
      })

      t.eq({}, findings)
    end
  )

  t.it("finds a clash between two known lines of one file", function()
    local clash = make_sut()

    local findings = clash.findings({
      { mode = "n", keys = "gx", source = "/p/a.lua:3" },
      { mode = "n", keys = "gx", source = "/p/a.lua:9" },
    })

    t.eq(
      { "gx was set by /p/a.lua:3, then by /p/a.lua:9" },
      vim.tbl_map(function(finding)
        return finding.message
      end, findings)
    )
  end)

  t.it("finds no clash between a seed with no known source and a later set", function()
    local clash = make_sut()

    local findings = clash.findings({
      { mode = "n", keys = "gx" },
      { mode = "n", keys = "gx", source = "/p/a.lua:9" },
    })

    t.eq({}, findings)
  end)
end)
