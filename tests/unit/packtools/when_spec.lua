local t = require("test.testutil")

local make_sut = function()
  return require("pantry.packtools.core.when")
end

t.describe("packtools when", function()
  t.it("loads late when no when is given", function()
    local when = make_sut()

    local read = when.read(nil)

    t.eq("late", read)
  end)

  t.it("keeps startup and late", function()
    local when = make_sut()

    local read = { when.read("startup"), when.read("late") }

    t.eq({ "startup", "late" }, read)
  end)

  t.it("reads an event description as a copy with its event and pattern", function()
    local when = make_sut()
    local written = { event = { "BufReadPre", "BufNewFile" }, pattern = "*.swift" }

    local read = when.read(written)

    t.eq({ { event = { "BufReadPre", "BufNewFile" }, pattern = "*.swift" }, false }, { read, read == written })
  end)

  t.it("loads late and gives a problem for text other than startup, late or used", function()
    local when = make_sut()

    local read = { when.read("VeryLazy") }

    t.eq({ "late", "must be startup, late, used or an event description" }, read)
  end)

  t.it("loads late and gives a problem for an event description with no event names", function()
    local when = make_sut()

    local read = vim.tbl_map(function(written)
      return { when.read(written) }
    end, { { pattern = "*.swift" }, { event = 42 }, { event = { "FileType", 7 } }, { event = {} } })

    local problem = { "late", "needs an event name or a list of event names" }
    t.eq({ problem, problem, problem, problem }, read)
  end)

  t.it("loads late and gives a problem for a pattern that is not text or a list of text", function()
    local when = make_sut()

    local read = { when.read({ event = "FileType", pattern = 42 }) }

    t.eq({ "late", "has a pattern that is not text or a list of text" }, read)
  end)

  t.it("loads late and gives a problem for an empty pattern", function()
    local when = make_sut()

    local read = vim.tbl_map(function(pattern)
      return { when.read({ event = "FileType", pattern = pattern }) }
    end, { "", { "lua", "" } })

    local problem = { "late", "has an empty pattern" }
    t.eq({ problem, problem }, read)
  end)

  t.it("loads late and gives a problem for an event description with a field other than event or pattern", function()
    local when = make_sut()

    local read = { when.read({ event = "FileType", ft = "swift" }) }

    t.eq({ "late", "has an unknown field ft" }, read)
  end)
end)
