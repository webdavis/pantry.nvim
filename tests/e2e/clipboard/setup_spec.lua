local t = require("test.testutil")
local Screen = require("test.functional.ui.screen")
local Helpers = require("tests.helpers")
local n = Helpers.n
local c = require("tests.helpers.clipboard").copying()
local eq = t.eq

t.describe("clipboard setup", function()
  Helpers.new_child()

  t.it("disable clears an active copy flash", function()
    c.setup('{ flash = { timeout = 10000 }, keys = { Y = "word" } }')
    c.open({ "one two" }, { 1, 4 })
    local screen = Screen.new(24, 6)
    screen:set_default_attr_ids({ [99] = { background = 0x123456 } })
    n.api.nvim_set_hl(0, "PantryClipboardCopy", { bg = 0x123456 })
    c.press("Y")
    screen:expect({ any = "{99:" })

    n.exec_lua([[require("pantry.clipboard").disable()]])

    screen:expect({ none = "{99:", timeout = 100 })
  end)

  t.it("disable removes the default flash highlight", function()
    c.setup()
    eq("IncSearch", n.api.nvim_get_hl(0, { name = "PantryClipboardCopy" }).link)

    n.exec_lua([[require("pantry.clipboard").disable()]])

    eq(nil, next(n.api.nvim_get_hl(0, { name = "PantryClipboardCopy", create = false })))
  end)

  t.it("setup and disable preserve a user's flash highlight", function()
    n.api.nvim_set_hl(0, "PantryClipboardCopy", { link = "Visual" })

    c.setup()
    n.exec_lua([[require("pantry.clipboard").disable()]])

    eq("Visual", n.api.nvim_get_hl(0, { name = "PantryClipboardCopy" }).link)
  end)

  t.it("exclusive selection flashes only the copied characters", function()
    c.setup('{ flash = { timeout = 10000 }, keys = { gy = "selection" } }')
    n.api.nvim_set_option_value("selection", "exclusive", {})
    c.open({ "abc" })
    local screen = Screen.new(24, 6)
    screen:set_default_attr_ids({ [99] = { background = 0x123456 } })
    n.api.nvim_set_hl(0, "PantryClipboardCopy", { bg = 0x123456 })

    c.press("vll", "gy")

    screen:expect({ any = "{99:ab}", timeout = 100 })
  end)

  t.it(
    "copy flashes a range, and from your own visual mapping reaches the clipboard and leaves the cursor where it was",
    function()
      c.setup("{ flash = { timeout = 10000 } }")
      n.exec_lua([[vim.keymap.set("x", "gy", function() require("pantry.clipboard").copy("selection") end)]])
      c.open({ "alpha beta gamma", "second line here" }, { 1, 6 })
      n.exec_lua([[require("pantry.clipboard").copy(function()
        return "alpha", "v", { from = { 1, 0 }, to = { 1, 4 }, regtype = "v" }
      end)]])
      eq({ { 0, 0, 0, 5, "PantryClipboardCopy" } }, c.flashed())
      eq("IncSearch", n.api.nvim_get_hl(0, { name = "PantryClipboardCopy" }).link)
      c.press("vee", "gy")
      eq({ "beta gamma", "v" }, { c.text(), c.regtype() })
      eq({ "n", { 1, 15 } }, { n.fn.mode(), n.api.nvim_win_get_cursor(0) })
    end
  )

  t.it(
    "operator, mapped as an expression, copies and flashes a motion, a longer key from keys still wins, and p pastes",
    function()
      c.setup('{ flash = { timeout = 10000 }, keys = { gyl = "line" } }')
      n.exec_lua([[vim.keymap.set("n", "gy", require("pantry.clipboard").operator, { expr = true })]])
      c.open({ "one", "  two words" })
      c.press("yy", "jw", "gyiw")
      eq({ "two", "v" }, { c.text(), c.regtype() })
      eq({ { 1, 2, 1, 5, "PantryClipboardCopy" } }, c.flashed())
      c.press("gyl")
      eq({ "  two words\n", "V" }, { c.text(), c.regtype() })
      eq({
        { message = "Copied: two", level = vim.log.levels.INFO },
        { message = "Copied:   two words", level = vim.log.levels.INFO },
      }, c.notices())
      c.press("ggp")
      eq({ "one", "  two words", "  two words" }, n.api.nvim_buf_get_lines(0, 0, -1, false))
      c.setup("{ flash = { operator = false, timeout = 10000 } }")
      n.exec_lua(
        [[vim.api.nvim_buf_clear_namespace(0, vim.api.nvim_create_namespace("pantry.clipboard.flash"), 0, -1)]]
      )
      c.press("gyiw")
      eq({ "two", {} }, { c.text(), c.flashed() })
    end
  )

  t.it("disable drops a copy that the operator started and no yank finished", function()
    c.setup()
    n.exec_lua([[vim.keymap.set("n", "gy", require("pantry.clipboard").operator, { expr = true })]])
    c.open({ "one" })
    c.press("gy")

    n.exec_lua([[require("pantry.clipboard").disable()]])

    c.press("iw")
    eq({}, c.notices())
  end)

  t.it("cancelling the operator does not announce the next unrelated yank", function()
    c.setup()
    n.exec_lua([[vim.keymap.set("n", "gy", require("pantry.clipboard").operator, { expr = true })]])
    c.open({ "one" })

    c.press("gy", "<Esc>", '"+yy')

    eq({}, c.notices())
  end)

  t.it("setup drops a pending operator from the previous configuration", function()
    c.setup()
    n.exec_lua([[vim.keymap.set("n", "gy", require("pantry.clipboard").operator, { expr = true })]])
    c.open({ "one" })
    c.press("gy")

    c.setup()
    c.press("iw")

    eq({}, c.notices())
  end)

  t.it("a count typed before a key reaches its copy", function()
    c.setup('{ keys = { Y = "line_end" } }')
    c.open({ "one aaa", "two bbb", "three" }, { 1, 4 })

    c.press("2Y")

    eq("aaa\ntwo bbb", c.text())
  end)
end)
