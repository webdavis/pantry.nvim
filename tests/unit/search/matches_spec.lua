local t = require("test.testutil")
local matches = require("pantry.search.matches")
local probe = require("pantry.search.probe")
local buffer = require("tests.helpers.search").buffer
local eq = t.eq

local spent_at_once = function()
  return function()
    return true
  end
end

local make_sut = function(read, start)
  local prepare = matches.new({}, read, function(_, found)
    return found
  end, function()
    return true, 0, false
  end, start or function() end)
  return function(buf, pattern, whole)
    return prepare(pattern)(buf, whole)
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
    inserting = function()
      return false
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

  t.it("stops at the first block of lines past the time budget and says how many rows it read", function()
    local buf = buffer(vim.split(("foo\n"):rep(2500), "\n", { trimempty = true }))
    local find = make_sut(probe, spent_at_once)

    local found = find(buf, "foo")

    eq({ 1000, 1000 }, { #found, found.scanned })
  end)

  t.it("a whole count reads every line, even after a partial one", function()
    local buf = buffer(vim.split(("foo\n"):rep(2500), "\n", { trimempty = true }))
    local find = make_sut(probe, spent_at_once)
    find(buf, "foo")

    local found = find(buf, "foo", true)

    eq({ 2500, nil }, { #found, found.scanned })
  end)

  t.it("a stopped count keeps case when native search counts the whole buffer", function()
    local upper = { row = 0, col = 4, end_col = 7 }
    local lower = { row = 0, col = 0, end_col = 3 }
    local partial = { upper, scanned = 1000 }
    local find = make_sut(case_probe({ ["\\CFoo"] = partial, ["\\cFoo"] = { lower, upper }, native_total = 9 }))

    local found = find(1, "Foo")

    eq(partial, found)
  end)

  t.it("a budgeted count leaves out a line over 100000 bytes and says it did", function()
    local buf = buffer({ "foo", ("x"):rep(100001) .. "foo", "foo" })
    local find = make_sut(probe, function()
      return function()
        return false
      end
    end)

    local found = find(buf, "foo")
    local whole = find(buf, "foo", true)

    eq({ 2, true, 3 }, { #found, found.skipped, #whole })
  end)

  t.it("keeps the last matches while the text changes in insert mode", function()
    local buf = buffer({ "foo" })
    local inserting = true
    local find = make_sut(vim.tbl_extend("force", probe, {
      inserting = function()
        return inserting
      end,
    }))
    local before = find(buf, "foo")
    vim.api.nvim_buf_set_lines(buf, 0, 0, false, { "a foo" })

    local typing = find(buf, "foo")
    inserting = false
    local after = find(buf, "foo")

    eq({ true, 2 }, { rawequal(before, typing), #after })
  end)
end)
