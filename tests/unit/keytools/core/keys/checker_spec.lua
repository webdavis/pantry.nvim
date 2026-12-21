local t = require("test.testutil")

local OPTIONS = { modes = { "n" }, allow = {} }

local make_sut = function(mappings, recorded)
  local reads, converted = { mappings }, { count = 0 }
  local capture = function()
    return #reads > 1 and table.remove(reads, 1) or reads[1]
  end
  local records = function(captured)
    converted.count = converted.count + 1
    return captured
  end
  return require("pantry.keytools.core.keys.checker").new({
    read = function()
      return records(capture())
    end,
    capture = capture,
    records = records,
    index_lines = function()
      return {}
    end,
    roots = function()
      return { runtime = "/runtime" }
    end,
    record = function() end,
    recorded = function()
      return recorded
    end,
    typed = function(written)
      return (written:gsub("<leader>", "<Space>"))
    end,
  }),
    reads,
    converted
end

t.describe("keytools checker", function()
  t.it("reports a mapping with no description and one that waits for a longer mapping", function()
    local checker = make_sut({
      { mode = "n", keys = { "a" }, desc = "A" },
      { mode = "n", keys = { "a", "b" } },
    })

    local findings = checker.findings(OPTIONS)

    t.eq({
      { check = "undescribed", mode = "n", keys = "ab", message = "ab has no description" },
      {
        check = "wait",
        mode = "n",
        keys = "a",
        message = "a waits for the next key because longer mappings start with it",
      },
    }, findings)
  end)

  t.it("reports a mapping that changed since the checker started", function()
    local checker, reads = make_sut({ { mode = "n", keys = { "x" }, desc = "X", id = "1" } })
    checker.start(OPTIONS)
    reads[1] = { { mode = "n", keys = { "x" }, desc = "X", id = "2" } }

    local findings = checker.findings(OPTIONS)

    t.eq(
      { "replaced" },
      vim.tbl_map(function(finding)
        return finding.check
      end, findings)
    )
  end)

  t.it("keeps the mappings it starts with as they are until findings are asked for", function()
    local checker, reads, converted = make_sut({ { mode = "n", keys = { "x" }, desc = "X", id = "1" } })
    checker.start(OPTIONS)
    local at_start = converted.count
    reads[1] = { { mode = "n", keys = { "x" }, desc = "X", id = "2" } }

    local findings = checker.findings(OPTIONS)

    t.eq({ 0, "replaced" }, { at_start, findings[1].check })
  end)

  t.it("leaves out a clash on a key the allow list writes with the leader", function()
    local options = { modes = { "n" }, allow = { "<leader>x" }, record = true }
    local checker = make_sut({}, {
      { mode = "n", keys = "<Space>x", source = "/p/a.lua:3" },
      { mode = "n", keys = "<Space>x", source = "/p/b.lua:7" },
    })
    checker.start(options)

    local findings = checker.findings(options)

    t.eq({}, findings)
  end)
end)
