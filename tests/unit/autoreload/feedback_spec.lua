local t = require("test.testutil")
local feedback = require("pantry.autoreload.feedback")
local eq = t.eq

local make_sut = function(opts)
  local seen = { highlights = {}, notices = {} }
  local sut = feedback.new(opts, {
    highlight = function(buf, ranges, timeout)
      table.insert(seen.highlights, { buf = buf, ranges = ranges, timeout = timeout })
    end,
    notify = function(message)
      table.insert(seen.notices, tostring(message))
    end,
  })
  return sut, seen
end

t.describe("autoreload feedback", function()
  t.it("a reload highlights the changed lines for a second and a half", function()
    local sut, seen = make_sut({})

    sut(7, { "a", "b" }, { "a", "B", "c" })

    eq({ { buf = 7, ranges = { { 2, 3 } }, timeout = 1500 } }, seen.highlights)
  end)

  t.it("highlight.timeout sets how long the highlight stays", function()
    local sut, seen = make_sut({ highlight = { timeout = 200 } })

    sut(7, { "a" }, { "b" })

    eq(200, seen.highlights[1].timeout)
  end)

  t.it("highlight = false highlights nothing", function()
    local sut, seen = make_sut({ highlight = false })

    sut(7, { "a" }, { "b" })

    eq({}, seen.highlights)
  end)

  t.it("a reload gives one notice that counts the changed lines", function()
    local sut, seen = make_sut({})

    sut(7, { "a", "b" }, { "a", "B", "c" })

    eq({ "reloaded: 2 lines changed on disk" }, seen.notices)
  end)

  t.it("a reload that changed no line gives no notice", function()
    local sut, seen = make_sut({})

    sut(7, { "a" }, { "a" })

    eq({}, seen.notices)
  end)

  t.it("notify = false gives no notice", function()
    local sut, seen = make_sut({ notify = false })

    sut(7, { "a" }, { "b" })

    eq({}, seen.notices)
  end)

  t.it("with highlight and notify both off there is nothing to do", function()
    local sut = make_sut({ highlight = false, notify = false })

    eq(nil, sut)
  end)
end)
