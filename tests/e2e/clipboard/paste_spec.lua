local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local c = require("tests.helpers.clipboard").copying()
local eq = t.eq

local puts_fire_events = vim.fn.exists("##TextPutPost") == 1

local paste_marks = function()
  return n.exec_lua(function()
    return vim.api.nvim_buf_get_extmarks(0, vim.api.nvim_get_namespaces()["pantry.clipboard.paste"], 0, -1, {})
  end)
end

local copy_marks = function()
  return n.exec_lua(function()
    return vim.api.nvim_buf_get_extmarks(0, vim.api.nvim_get_namespaces()["pantry.clipboard.flash"], 0, -1, {})
  end)
end

local skip_without_put_events = function()
  return t.skip(not puts_fire_events, "a paste flash needs TextPutPost, from Neovim 0.13")
end

t.describe("clipboard paste flash", function()
  c.new_child()

  t.it('".p flashes nothing, since its text lands after the put event', function()
    if skip_without_put_events() then
      return
    end
    c.setup("{ flash = { timeout = 10000 } }")
    c.open({ "abc" })

    c.press("AXYZ<Esc>", '0".p')

    t.eq({ "aXYZbcXYZ" }, n.api.nvim_buf_get_lines(0, 0, -1, false))
    t.eq(
      {},
      n.exec_lua(
        [[return vim.api.nvim_buf_get_extmarks(0, vim.api.nvim_get_namespaces()["pantry.clipboard.paste"], 0, -1, {})]]
      )
    )
  end)

  t.it("a put of an empty charwise register flashes nothing", function()
    if skip_without_put_events() then
      return
    end
    c.setup("{ flash = { timeout = 10000 } }")
    c.open({ "abc" }, { 1, 1 })
    n.fn.setreg("a", "", "v")

    c.press('"ap')

    t.eq(
      {},
      n.exec_lua(
        [[return vim.api.nvim_buf_get_extmarks(0, vim.api.nvim_get_namespaces()["pantry.clipboard.paste"], 0, -1, {})]]
      )
    )
  end)

  t.it("a put of an empty linewise register flashes nothing", function()
    if skip_without_put_events() then
      return
    end
    c.setup("{ flash = { timeout = 10000 } }")
    c.open({ "abc" }, { 1, 1 })
    n.fn.setreg("a", {}, "V")

    n.command('silent! normal! "ap')

    t.eq(
      {},
      n.exec_lua(
        [[return vim.api.nvim_buf_get_extmarks(0, vim.api.nvim_get_namespaces()["pantry.clipboard.paste"], 0, -1, {})]]
      )
    )
  end)

  t.it("a charwise put flashes only the characters it added", function()
    if skip_without_put_events() then
      return
    end
    c.setup("{ flash = { timeout = 10000 } }")
    c.open({ "one two" }, { 1, 3 })
    n.fn.setreg("a", "XY", "v")
    local screen = c.flash_screen()

    c.press('"ap')

    screen:expect({ any = "one {98:X%^?Y}two" })
  end)

  t.it("a linewise put flashes the lines it added", function()
    if skip_without_put_events() then
      return
    end
    c.setup("{ flash = { timeout = 10000 } }")
    c.open({ "one", "two" })
    n.fn.setreg("a", { "L1", "L2" }, "V")
    local screen = c.flash_screen()

    c.press('"ap')

    screen:expect({ any = "one +|\n{98:%^?L1} +|\n{98:L2} +|\ntwo " })
  end)

  t.it("a blockwise put flashes the block, not the whole lines", function()
    if skip_without_put_events() then
      return
    end
    c.setup("{ flash = { timeout = 10000 } }")
    c.open({ "1234", "5678" }, { 1, 1 })
    n.fn.setreg("a", { "ab", "cd" }, "\22")
    local screen = c.flash_screen()

    c.press('"ap')

    screen:expect({ any = "12{98:%^?ab}34 +|\n56{98:cd}78 " })
  end)

  t.it("a second put replaces the flash of the first", function()
    if skip_without_put_events() then
      return
    end
    c.setup("{ flash = { timeout = 10000 } }")
    c.open({ "one", "two" })
    n.fn.setreg("a", "XY", "v")
    local screen = c.flash_screen()
    c.press('"ap')
    screen:expect({ any = "{98:" })

    c.press('j"ap')

    screen:expect({ any = "oXYne +|\ntwo{98:X%^?Y} ", timeout = 2000 })
  end)

  t.it("disable clears a showing paste flash, and a put after it flashes nothing", function()
    if skip_without_put_events() then
      return
    end
    c.setup("{ flash = { timeout = 10000 } }")
    c.open({ "one" })
    n.fn.setreg("a", "XY", "v")
    local screen = c.flash_screen()
    c.press('"ap')
    screen:expect({ any = "{98:" })

    n.exec_lua([[require("pantry.clipboard").disable()]])
    screen:expect({ none = "{98:", timeout = 100 })
    c.press('"ap')

    screen:expect({ any = "oXYX%^Yne", none = "{98:", timeout = 100 })
  end)

  t.it("setup again clears a showing paste flash", function()
    if skip_without_put_events() then
      return
    end
    c.setup("{ flash = { timeout = 10000 } }")
    c.open({ "one" })
    n.fn.setreg("a", "XY", "v")
    local screen = c.flash_screen()
    c.press('"ap')
    screen:expect({ any = "{98:" })

    c.setup("{ flash = { timeout = 10000 } }")

    screen:expect({ none = "{98:", timeout = 100 })
  end)

  t.it("flash.paste = false leaves a put unhighlighted and still flashes a copy", function()
    if skip_without_put_events() then
      return
    end
    c.setup('{ flash = { paste = false, timeout = 10000 }, keys = { Y = "line" } }')
    c.open({ "one" })
    n.fn.setreg("a", "XY", "v")
    local screen = c.flash_screen()

    c.press('"ap')
    screen:expect({ any = "oX%^Yne", none = "{98:", timeout = 100 })
    c.press("Y")

    screen:expect({ any = "{99:oX%^?Yne}" })
  end)

  t.it("flash = false leaves a put unhighlighted", function()
    if skip_without_put_events() then
      return
    end
    c.setup("{ flash = false }")
    c.open({ "one" })
    n.fn.setreg("a", "XY", "v")
    local screen = c.flash_screen()

    c.press('"ap')

    screen:expect({ any = "oX%^Yne", none = "{98:", timeout = 100 })
  end)

  t.it("a paste into a terminal flashes nothing, since the text goes to the job", function()
    if skip_without_put_events() then
      return
    end
    c.setup("{ flash = { timeout = 10000 } }")
    n.command("terminal cat")
    c.press("i")

    n.api.nvim_paste("pasted", false, -1)

    eq({}, paste_marks())
  end)

  t.it("a put into another window flashes there", function()
    if skip_without_put_events() then
      return
    end
    c.setup("{ flash = { timeout = 10000 } }")
    c.open({ "one" })
    n.fn.setreg("a", "XY", "v")
    local screen = c.flash_screen()
    n.command("new")

    n.exec_lua(function()
      vim.fn.win_execute(vim.fn.win_getid(vim.fn.winnr("j")), 'normal! "ap')
    end)

    screen:expect({ any = "o{98:XY}ne" })
  end)

  t.it(":put and nvim_put() flash the text they add", function()
    if skip_without_put_events() then
      return
    end
    c.setup("{ flash = { timeout = 10000 } }")
    c.open({ "one" })
    n.fn.setreg("a", { "L1" }, "V")
    local screen = c.flash_screen()

    n.command("put a")
    screen:expect({ any = "{98:%^?L1}" })
    n.api.nvim_put({ "Z" }, "c", false, false)

    screen:expect({ any = "{98:%^?Z}L1", none = "{98:L1", timeout = 2000 })
  end)

  t.it("a dot-repeated put flashes the repeated text alone", function()
    if skip_without_put_events() then
      return
    end
    c.setup("{ flash = { timeout = 10000 } }")
    c.open({ "one" })
    n.fn.setreg("a", "XY", "v")
    local screen = c.flash_screen()

    c.press('"ap', ".")

    screen:expect({ any = "oXY{98:X%^?Y}ne", timeout = 2000 })
  end)

  t.it("a macro of 200 puts leaves one flash behind", function()
    if skip_without_put_events() then
      return
    end
    c.setup("{ flash = { timeout = 10000 } }")
    c.open({ "one" })
    n.fn.setreg("a", "X", "v")

    c.press('qq"apq', "199@q")

    eq({ "o" .. ("X"):rep(200) .. "ne" }, n.api.nvim_buf_get_lines(0, 0, -1, false))
    eq(1, #paste_marks())
  end)

  t.it("flash.timeout = 0 clears the paste flash at once, as it does a copy's", function()
    if skip_without_put_events() then
      return
    end
    c.setup("{ flash = { timeout = 0 } }")
    c.open({ "one" })
    n.fn.setreg("a", "XY", "v")

    c.press('"ap')

    t.retry(nil, 1000, function()
      eq({}, paste_marks())
    end)
  end)

  t.it("a put into a buffer wiped before its flash ends raises no error", function()
    if skip_without_put_events() then
      return
    end
    c.setup('{ flash = { timeout = 50 }, keys = { Y = "line" } }')
    c.open({ "one" })
    n.command("enew")
    n.fn.setreg("a", "XY", "v")
    c.press('"ap')
    n.command("bwipe!")

    c.press("Y")
    t.retry(nil, 1000, function()
      eq({}, copy_marks())
    end)

    eq("", n.api.nvim_get_vvar("errmsg"))
  end)

  t.it("a copy, by a key or by the operator, never flashes as a paste", function()
    if skip_without_put_events() then
      return
    end
    c.setup('{ flash = { operator = false, timeout = 10000 }, keys = { Y = "line" } }')
    c.map_operator("gy")
    c.open({ "one", "two" })
    local screen = c.flash_screen()

    c.press("Y", "jgyiw")

    screen:expect({ any = "{99:one}.*%^two", none = "{98:", timeout = 2000 })
  end)

  t.it("without put events, setup succeeds and a put flashes nothing", function()
    if t.skip(puts_fire_events, "puts fire TextPutPost on this Neovim") then
      return
    end
    c.setup("{ flash = { timeout = 10000 } }")
    c.open({ "one" })
    n.fn.setreg("a", "XY", "v")
    local screen = c.flash_screen()

    c.press('"ap')

    screen:expect({ any = "oX%^Yne", none = "{98:", timeout = 100 })
    eq({}, paste_marks())
  end)

  t.it("a put with a count flashes every copy it added", function()
    if skip_without_put_events() then
      return
    end
    c.setup("{ flash = { timeout = 10000 } }")
    c.open({ "one" })
    n.fn.setreg("a", "XY", "v")
    local screen = c.flash_screen()

    c.press('3"ap')

    screen:expect({ any = "o{98:XYXYX%^?Y}ne" })
  end)

  t.it("2P flashes both copies it added before the cursor", function()
    if skip_without_put_events() then
      return
    end
    c.setup("{ flash = { timeout = 10000 } }")
    c.open({ "one" }, { 1, 1 })
    n.fn.setreg("a", "XY", "v")
    local screen = c.flash_screen()

    c.press('2"aP')

    screen:expect({ any = "o{98:XYX%^?Y}ne" })
  end)

  t.it("a put over a selection flashes the text that replaced it", function()
    if skip_without_put_events() then
      return
    end
    c.setup("{ flash = { timeout = 10000 } }")
    c.open({ "one two three" })
    n.fn.setreg("a", "XY", "v")
    local screen = c.flash_screen()

    c.press("wviw", '"ap')

    screen:expect({ any = "one {98:X%^?Y} three" })
  end)

  t.it("a blockwise put of wide and multibyte characters flashes the block alone", function()
    if skip_without_put_events() then
      return
    end
    c.setup("{ flash = { timeout = 10000 } }")
    c.open({ "aé", "cd" })
    n.fn.setreg("a", { "日é", "ü日" }, "\22")
    local screen = c.flash_screen()

    c.press('"ap')

    screen:expect({ any = "a{98:%^?日é}é +|\nc{98:ü日}d " })
  end)
end)
