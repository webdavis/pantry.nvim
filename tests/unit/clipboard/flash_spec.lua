local t = require("test.testutil")
local flash = require("pantry.clipboard.flash")
local eq = t.eq

local word = { from = { 1, 5 }, to = { 1, 14 }, regtype = "v" }

local shown = function(range, option)
  local calls = {}
  local flasher = flash.new(1, "PantryClipboardCopy", function(buf, _, group, start, finish, opts)
    table.insert(calls, { buf = buf, group = group, start = start, finish = finish, opts = opts })
  end)
  flasher.show(7, range, option)
  return calls
end

t.describe("clipboard flash", function()
  t.it("a range is highlighted from its first character through its last, for 200 ms", function()
    eq({
      {
        buf = 7,
        group = "PantryClipboardCopy",
        start = { 0, 5 },
        finish = { 0, 14 },
        opts = { regtype = "v", inclusive = true, timeout = 200, priority = 10000 },
      },
    }, shown(word, true))
  end)

  t.it("flash = false highlights nothing", function()
    eq({}, shown(word, false))
  end)

  t.it("flash.timeout sets how long the highlight stays, and an empty table keeps 200 ms", function()
    eq(750, shown(word, { timeout = 750 })[1].opts.timeout)
    eq(200, shown(word, {})[1].opts.timeout)
  end)

  t.it("a copy that has no range in the buffer highlights nothing", function()
    eq({}, shown(nil, true))
  end)

  t.it(
    "flash.operator = false highlights nothing for the operator's yank, and still flashes every other copy",
    function()
      local quiet_operator = { operator = false, timeout = 750 }

      eq({}, shown(word, flash.for_operator(quiet_operator)))
      eq(750, shown(word, quiet_operator)[1].opts.timeout)
      eq(750, shown(word, flash.for_operator({ timeout = 750 }))[1].opts.timeout)
      eq(1, #shown(word, flash.for_operator(true)))
      eq({}, shown(word, flash.for_operator(false)))
    end
  )

  t.it("flash.paste = false highlights nothing for a put, and keeps every copy's flash and timeout", function()
    local quiet_paste = { paste = false, timeout = 750 }

    eq({}, shown(word, flash.for_paste(quiet_paste)))
    eq(750, shown(word, quiet_paste)[1].opts.timeout)
    eq(750, shown(word, flash.for_paste({ timeout = 750 }))[1].opts.timeout)
    eq(1, #shown(word, flash.for_paste(true)))
    eq({}, shown(word, flash.for_paste(false)))
  end)
end)
