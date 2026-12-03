local t = require("test.testutil")
local matches = require("pantry.search.matches")
local probe = require("pantry.search.probe")
local buffer = require("tests.helpers.search").buffer
local eq = t.eq

local make_sut = function(read)
  local prepare = matches.new({}, read, function(_, found)
    return found
  end, function()
    return true, 0, false
  end)
  return function(buf, pattern)
    return prepare(pattern)(buf)
  end
end

local case_probe = function(values)
  return {
    case = function()
      return true, true
    end,
    tick = function()
      return 1
    end,
    find = function(_, pattern)
      return values[pattern] or {}
    end,
    native_total = function()
      return values.native_total
    end,
  }
end

t.describe("search matches", function()
  t.it("finds matches with their row and byte columns", function()
    local buf = buffer({ "foo bar foo", "bar", "  foo" })
    local find = make_sut(probe)

    local found = find(buf, "foo")

    eq({
      { row = 0, col = 0, end_col = 3 },
      { row = 0, col = 8, end_col = 11 },
      { row = 2, col = 2, end_col = 5 },
    }, found)
  end)

  t.it("finds nothing for a pattern that does not compile", function()
    local buf = buffer({ "foo" })
    local find = make_sut(probe)

    local found = find(buf, "\\(foo")

    eq({}, found)
  end)

  t.it("smartcase keeps case for uppercase text without a conflicting native count", function()
    local upper = { row = 0, col = 4, end_col = 7 }
    local lower = { row = 0, col = 0, end_col = 3 }
    local find = make_sut(case_probe({ ["\\CFoo"] = { upper }, ["\\cFoo"] = { lower, upper } }))

    local found = find(1, "Foo")

    eq({ upper }, found)
  end)

  t.it("smartcase folds case when native search finds more matches", function()
    local upper = { row = 0, col = 4, end_col = 7 }
    local lower = { row = 0, col = 0, end_col = 3 }
    local find = make_sut(case_probe({ ["\\CFoo"] = { upper }, ["\\cFoo"] = { lower, upper }, native_total = 2 }))

    local found = find(1, "Foo")

    eq({ lower, upper }, found)
  end)

  t.it("scans again after the buffer changes", function()
    local buf = buffer({ "foo" })
    local find = make_sut(probe)
    find(buf, "foo")
    vim.api.nvim_buf_set_lines(buf, 0, 0, false, { "a foo" })

    local found = find(buf, "foo")

    eq({ { row = 0, col = 2, end_col = 5 }, { row = 1, col = 0, end_col = 3 } }, found)
  end)
end)
