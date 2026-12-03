local t = require("test.testutil")
local flash = require("pantry.clipboard.flash")
local eq = t.eq

local word = { from = { 1, 5 }, to = { 1, 14 }, regtype = "v" }

local shown = function(range, option)
  local calls = {}
  local flasher = flash.new(1, function(buf, _, group, start, finish, opts)
    table.insert(calls, { buf = buf, group = group, start = start, finish = finish, opts = opts })
  end)
  flasher.show(7, range, option)
  return calls
end

t.describe("clipboard flash", function()
  t.after_each(function()
    vim.cmd("highlight clear PantryClipboardCopy")
  end)

  t.it("a range is highlighted from its first character through its last, for 200 ms", function()
    eq({
      {
        buf = 7,
        group = "PantryClipboardCopy",
        start = { 0, 5 },
        finish = { 0, 14 },
        opts = { regtype = "v", inclusive = true, timeout = 200 },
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

  t.it("define links PantryClipboardCopy to IncSearch, and keeps a color you set first", function()
    vim.cmd("highlight clear PantryClipboardCopy")

    flash.define()

    eq("IncSearch", vim.api.nvim_get_hl(0, { name = "PantryClipboardCopy" }).link)
    vim.api.nvim_set_hl(0, "PantryClipboardCopy", { link = "Visual" })
    flash.define()
    eq("Visual", vim.api.nvim_get_hl(0, { name = "PantryClipboardCopy" }).link)
  end)
end)
