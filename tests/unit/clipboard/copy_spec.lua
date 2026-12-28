local t = require("test.testutil")
local copy = require("pantry.clipboard.copy")
local eq = t.eq

local fakes = function(failure)
  local seen = { written = {}, notices = {}, flashed = {} }
  seen.deps = {
    write = function(text, regtype)
      table.insert(seen.written, { text = text, regtype = regtype })
      return failure
    end,
    notify = function(message, level)
      table.insert(seen.notices, { message = message, level = level })
    end,
    flash = function(buf, range)
      table.insert(seen.flashed, { buf = buf, range = range })
    end,
    width = function()
      return 80
    end,
  }
  return seen
end

local returning = function(...)
  local values = { ... }
  return {
    label = "paragraph",
    text = function()
      return values[1], values[2], values[3], values[4]
    end,
  }
end

t.describe("clipboard copy", function()
  t.it("a copy with a name says its name", function()
    eq("Copied relative path", copy.notice({ label = "relative path", text = "lua/a.lua" }, 80))
  end)

  t.it("a copy with a name that took several lines also says how many", function()
    eq("Copied paragraph (2 lines)", copy.notice({ label = "paragraph", text = "first\nsecond\n", regtype = "V" }, 80))
  end)

  t.it("a copy without a name says how many lines it took", function()
    eq("Copied 3 lines", copy.notice({ text = "first\nsecond\nthird", regtype = "v" }, 80))
    eq("Copied 1 line", copy.notice({ text = "only\n", regtype = "V" }, 80))
  end)

  t.it("a copy without a name that took part of a line says how many characters", function()
    eq("Copied 2 characters", copy.notice({ text = "界界", regtype = "v" }, 80))
    eq("Copied 1 character", copy.notice({ text = "a", regtype = "v" }, 80))
  end)

  t.it("a copy from a range of lines counts the lines of the range, not of its text", function()
    eq(
      "Copied github lines (3 lines)",
      copy.notice({ label = "github lines", text = "https://x#L3-L5", lines = 3 }, 80)
    )
  end)

  t.it("a notice too wide for the message line drops the amount, then the name", function()
    eq("Copied inside double quotes", copy.notice({ label = "inside double quotes", text = "a\nb", regtype = "v" }, 30))
    eq("Copied", copy.notice({ label = "inside double quotes", text = "a\nb", regtype = "v" }, 20))
  end)

  t.it("a notice too wide for its warning drops the name, then cuts the warning", function()
    local warning = "the commit is not pushed yet, the buffer has unsaved changes"
    local copied = { label = "github link", text = "https://x#L3", warning = warning }

    eq("Copied: " .. warning, copy.notice(copied, 68))
    eq("Copied github link: " .. warning, copy.notice(copied, 80))
    eq("Copied: the commit", copy.notice(copied, 18))
  end)

  t.it("a notice measures its width in screen cells, so a double-width name fits its cells", function()
    eq("Copied 界界界", copy.notice({ label = "界界界", text = "a" }, 13))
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

  t.it("a copy says what it copied and never the text itself", function()
    local seen = fakes()

    copy.run(returning("token=secret\nsecond"), {}, seen.deps)

    eq({ { message = "Copied paragraph (2 lines)", level = vim.log.levels.INFO } }, seen.notices)
  end)

  t.it("a named copy from a selection over several lines says how many lines it came from", function()
    local seen = fakes()

    copy.run(returning("lua/a.lua:3-5"), { first_line = 3, last_line = 5 }, seen.deps)

    eq("Copied paragraph (3 lines)", seen.notices[1].message)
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

  t.it("a copy the clipboard refuses warns with the reason in place of Copied, and flashes nothing", function()
    local seen = fakes("the clipboard command failed")
    local range = { from = { 1, 0 }, to = { 1, 4 }, regtype = "v" }

    copy.run(returning("inner", "v", range), { buf = 7 }, seen.deps)

    eq({ { message = "Not copied: the clipboard command failed", level = vim.log.levels.WARN } }, seen.notices)
    eq({}, seen.flashed)
  end)

  t.it("a copy that warns with a fourth value copies, and the notice warns why", function()
    local seen = fakes()

    copy.run(returning("text", nil, nil, "the commit is not pushed yet"), {}, seen.deps)

    eq({ { text = "text" } }, seen.written)
    eq({ { message = "Copied paragraph: the commit is not pushed yet", level = vim.log.levels.WARN } }, seen.notices)
  end)

  t.it("a notice of several lines is fitted as one line", function()
    eq("Nothing to copy: one two", copy.fit("Nothing to copy: one\r\ntwo", 40))
    eq("Nothing to copy: one", copy.fit("Nothing to copy: one\ntwo", 20))
  end)

  t.it("an accent stored as a character of its own takes no room and stays with its letter", function()
    local accented = "e\u{301}"

    eq(accented:rep(20), copy.fit(accented:rep(20), 20))
    eq(accented:rep(5), copy.fit(accented:rep(20), 5))
  end)

  t.it("a very long notice is cut at once", function()
    local started = vim.uv.hrtime()

    eq(("x"):rep(80), copy.fit(("x"):rep(32000), 80))

    t.ok(vim.uv.hrtime() - started < 1e9)
  end)
end)
