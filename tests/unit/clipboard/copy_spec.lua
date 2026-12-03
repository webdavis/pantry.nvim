local t = require("test.testutil")
local copy = require("pantry.clipboard.copy")
local eq = t.eq

local fakes = function()
  local seen = { written = {}, notices = {}, flashed = {} }
  seen.deps = {
    write = function(text, regtype)
      table.insert(seen.written, { text = text, regtype = regtype })
    end,
    notify = function(message, level)
      table.insert(seen.notices, { message = message, level = level })
    end,
    flash = function(buf, range)
      table.insert(seen.flashed, { buf = buf, range = range })
    end,
  }
  return seen
end

local returning = function(...)
  local values = { ... }
  return {
    text = function()
      return values[1], values[2], values[3]
    end,
  }
end

t.describe("clipboard copy", function()
  t.it("a short single-line preview is the line itself", function()
    eq("short line", copy.preview("short line"))
  end)

  t.it("a long line is cut short in the preview", function()
    eq(("x"):rep(60) .. "...", copy.preview(("x"):rep(200)))
  end)

  t.it("a long line is cut on a character boundary", function()
    eq(("é"):rep(60) .. "...", copy.preview(("é"):rep(200)))
  end)

  t.it("a multi-line copy is counted rather than printed", function()
    eq("first (3 lines)", copy.preview("first\nsecond\nthird"))
  end)

  t.it("the newline that ends a linewise copy is not counted as a line", function()
    eq("only", copy.preview("only\n"))
    eq("first (2 lines)", copy.preview("first\nsecond\n"))
  end)

  t.it("the text a copy returns goes to the clipboard", function()
    local seen = fakes()

    copy.run(returning("inner text"), {}, seen.deps)

    eq({ { text = "inner text" } }, seen.written)
  end)

  t.it("a copy says how its text pastes with a second value", function()
    local seen = fakes()

    copy.run(returning("bet\n li", "b"), {}, seen.deps)

    eq({ { text = "bet\n li", regtype = "b" } }, seen.written)
  end)

  t.it("a copy says where in the buffer its text came from with a third value, and that range flashes", function()
    local seen = fakes()
    local range = { from = { 1, 5 }, to = { 1, 14 }, regtype = "v" }

    copy.run(returning("inner text", "v", range), { buf = 7 }, seen.deps)

    eq({ { buf = 7, range = range } }, seen.flashed)
  end)

  t.it("a copy shows a preview of what was copied", function()
    local seen = fakes()

    copy.run(returning("first\nsecond"), {}, seen.deps)

    eq({ { message = "Copied: first (2 lines)", level = vim.log.levels.INFO } }, seen.notices)
  end)

  t.it("a copy that returns nothing warns and leaves the clipboard as it was", function()
    local seen = fakes()

    copy.run(returning(nil), {}, seen.deps)

    eq({}, seen.written)
    eq({ { message = "Nothing to copy", level = vim.log.levels.WARN } }, seen.notices)
  end)

  t.it("an empty string is nothing to copy", function()
    local seen = fakes()

    copy.run(returning(""), {}, seen.deps)

    eq({}, seen.written)
    eq(vim.log.levels.WARN, seen.notices[1].level)
  end)

  t.it("a copy says why it had nothing with a second value", function()
    local seen = fakes()

    copy.run(returning(nil, "no ( ) pair here"), {}, seen.deps)

    eq("Nothing to copy: no ( ) pair here", seen.notices[1].message)
  end)
end)
