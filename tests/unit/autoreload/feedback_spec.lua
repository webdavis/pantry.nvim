local t = require("test.testutil")
local feedback = require("pantry.autoreload.feedback")
local eq = t.eq

local make_sut = function(opts)
  local seen = { highlights = {}, notices = {}, timers = {} }
  local sut = feedback.new(opts, {
    highlight = function(buf, ranges, timeout)
      table.insert(seen.highlights, { buf = buf, ranges = ranges, timeout = timeout })
    end,
    notify = function(message)
      table.insert(seen.notices, tostring(message))
    end,
    name = function(buf)
      return ("file%d.txt"):format(buf)
    end,
    width = function()
      return 80
    end,
    defer = function(callback, ms)
      table.insert(seen.timers, { callback = callback, ms = ms })
      return function() end
    end,
  })
  seen.pass_time = function()
    local timers = seen.timers
    seen.timers = {}
    for _, timer in ipairs(timers) do
      timer.callback()
    end
  end
  return sut, seen
end

t.describe("autoreload feedback", function()
  t.it("a reload highlights the changed lines for a second and a half", function()
    local sut, seen = make_sut({})

    sut.reload(7, { "a", "b" }, { "a", "B", "c" })

    eq({ { buf = 7, ranges = { { 2, 3 } }, timeout = 1500 } }, seen.highlights)
  end)

  t.it("highlight.timeout sets how long the highlight stays", function()
    local sut, seen = make_sut({ highlight = { timeout = 200 } })

    sut.reload(7, { "a" }, { "b" })

    eq(200, seen.highlights[1].timeout)
  end)

  t.it("highlight = false highlights nothing", function()
    local sut, seen = make_sut({ highlight = false })

    sut.reload(7, { "a" }, { "b" })

    eq({}, seen.highlights)
  end)

  t.it("reloads close together give one notice after 50 ms", function()
    local sut, seen = make_sut({})

    sut.reload(1, { "a" }, { "b" })
    sut.reload(2, { "a", "b" }, { "a", "B", "c" })
    local before = vim.deepcopy(seen.notices)

    local ms = seen.timers[1].ms
    seen.pass_time()

    eq({ {}, 50, { "reloaded file1.txt (1 line), file2.txt (2 lines)" } }, { before, ms, seen.notices })
  end)

  t.it("a buffer reloaded twice is named once, with its latest change", function()
    local sut, seen = make_sut({})

    sut.reload(1, { "a" }, { "b" })
    sut.reload(1, { "b", "c" }, { "B", "C" })
    seen.pass_time()

    eq({ "reloaded file1.txt (2 lines)" }, seen.notices)
  end)

  t.it("a reload that changed no line gives no notice", function()
    local sut, seen = make_sut({})

    sut.reload(7, { "a" }, { "a" })
    seen.pass_time()

    eq({}, seen.notices)
  end)

  t.it("notify = false gives no notice", function()
    local sut, seen = make_sut({ notify = false })

    sut.reload(7, { "a" }, { "b" })
    seen.pass_time()

    eq({}, seen.notices)
  end)

  t.it("stop drops a notice that is still being collected", function()
    local sut, seen = make_sut({})
    sut.reload(7, { "a" }, { "b" })

    sut.stop()
    seen.pass_time()

    eq({}, seen.notices)
  end)

  t.it("with highlight and notify both off there is nothing to do", function()
    local sut = make_sut({ highlight = false, notify = false })

    eq(nil, sut)
  end)
end)
