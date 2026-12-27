local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local c = require("tests.helpers.clipboard").copying()
local eq = t.eq

local paste_link = function()
  return n.api.nvim_get_hl(0, { name = "PantryClipboardPaste" }).link
end

t.describe("clipboard setup", function()
  c.new_child()

  t.it("disable clears an active copy flash", function()
    c.setup('{ flash = { timeout = 10000 }, keys = { Y = "word" } }')
    c.open({ "one two" }, { 1, 4 })
    local screen = c.flash_screen()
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

  t.it("the paste flash links to Cursor until disable removes it", function()
    n.command("set termguicolors | colorscheme habamax")
    c.setup()
    eq("Cursor", n.api.nvim_get_hl(0, { name = "PantryClipboardPaste" }).link)

    n.exec_lua([[require("pantry.clipboard").disable()]])

    eq(nil, next(n.api.nvim_get_hl(0, { name = "PantryClipboardPaste", create = false })))
  end)

  t.it("setup and disable preserve a user's paste flash highlight", function()
    n.api.nvim_set_hl(0, "PantryClipboardPaste", { link = "Visual" })

    c.setup()
    n.exec_lua([[require("pantry.clipboard").disable()]])

    eq("Visual", n.api.nvim_get_hl(0, { name = "PantryClipboardPaste" }).link)
  end)

  t.it("the paste flash links to DiffAdd when Cursor draws nothing in the colour mode", function()
    n.command("set notermguicolors | colorscheme desert")
    c.setup()
    eq("DiffAdd", paste_link())

    n.command("set termguicolors | colorscheme habamax | highlight clear Cursor")
    c.setup()

    eq("DiffAdd", paste_link())
  end)

  t.it("a colorscheme or a colour mode change decides the paste flash's link again", function()
    n.command("set notermguicolors | colorscheme habamax")
    c.setup()
    eq("Cursor", paste_link())

    n.command("colorscheme desert")
    eq("DiffAdd", paste_link())
    n.command("colorscheme habamax")
    eq("Cursor", paste_link())
    n.command("highlight Cursor ctermbg=NONE ctermfg=NONE")
    n.command("set termguicolors")
    eq("Cursor", paste_link())
    n.command("set notermguicolors")
    eq("DiffAdd", paste_link())
    n.command("set termguicolors")
    eq("Cursor", paste_link())

    n.exec_lua([[require("pantry.clipboard").disable()]])
    eq(nil, next(n.api.nvim_get_hl(0, { name = "PantryClipboardPaste", create = false })))
  end)

  t.it("a user's paste flash highlight stays through colorscheme and colour mode changes", function()
    n.exec_lua(function()
      local mine = function()
        vim.api.nvim_set_hl(0, "PantryClipboardPaste", { link = "Visual" })
      end
      mine()
      vim.api.nvim_create_autocmd("ColorScheme", { callback = mine })
    end)

    c.setup()
    n.command("colorscheme desert")
    eq("Visual", paste_link())
    n.command("set notermguicolors | colorscheme habamax")
    eq("Visual", paste_link())
    n.command("set termguicolors")
    eq("Visual", paste_link())
    n.exec_lua([[require("pantry.clipboard").disable()]])

    eq("Visual", paste_link())
  end)

  t.it("exclusive selection flashes only the copied characters", function()
    c.setup('{ flash = { timeout = 10000 }, keys = { gy = "selection" } }')
    n.api.nvim_set_option_value("selection", "exclusive", {})
    c.open({ "abc" })
    local screen = c.flash_screen()

    c.press("vll", "gy")

    screen:expect({ any = "{99:ab}", timeout = 100 })
  end)

  t.it("a custom copy flashes the range it returns", function()
    c.setup("{ flash = { timeout = 10000 } }")
    c.open({ "alpha beta gamma" }, { 1, 6 })
    local screen = c.flash_screen()

    n.exec_lua([[require("pantry.clipboard").copy(function()
      return "alpha", "v", { from = { 1, 0 }, to = { 1, 4 }, regtype = "v" }
    end)]])

    screen:expect({ any = "{99:alpha}" })
  end)

  t.it("a user visual mapping copies the selection", function()
    c.setup()
    n.exec_lua([[vim.keymap.set("x", "gy", function() require("pantry.clipboard").copy("selection") end)]])
    c.open({ "alpha beta gamma" }, { 1, 6 })

    c.press("vee", "gy")

    eq({ "beta gamma", "v" }, { c.text(), c.regtype() })
  end)

  t.it("copying a selection returns to normal mode at the same cursor position", function()
    c.setup('{ keys = { gy = "selection" } }')
    c.open({ "alpha beta gamma" }, { 1, 6 })
    c.press("vee")
    local cursor = n.api.nvim_win_get_cursor(0)

    c.press("gy")

    eq({ "n", cursor }, { n.fn.mode(), n.api.nvim_win_get_cursor(0) })
  end)

  t.it("the operator copies the motion into the clipboard", function()
    c.setup()
    c.map_operator("gy")
    c.open({ "  two words" }, { 1, 2 })

    c.press("gyiw")

    eq({ "two", "v" }, { c.text(), c.regtype() })
  end)

  t.it("keys maps the operator by its name, beside a visual copy on the same key", function()
    c.setup('{ keys = { gy = { "operator", "selection" } } }')
    c.open({ "  two words" }, { 1, 2 })

    c.press("gyiw")

    eq({ "two", "v" }, { c.text(), c.regtype() })
    eq("clipboard: Copy a motion", n.fn.maparg("gy", "n", false, true).desc)
  end)

  t.it("the operator says how much it copied", function()
    c.setup()
    c.map_operator("gy")
    c.open({ "  two words" }, { 1, 2 })

    c.press("gyiw")

    eq({ { message = "Copied 3 characters", level = vim.log.levels.INFO } }, c.notices())
  end)

  t.it("the operator flashes the text selected by its motion", function()
    c.setup("{ flash = { timeout = 10000 } }")
    c.map_operator("gy")
    c.open({ "  two words" }, { 1, 2 })
    local screen = c.flash_screen()

    c.press("gyiw")

    screen:expect({ any = "{99:%^two}" })
  end)

  t.it("a longer copy key takes precedence over the operator", function()
    c.setup('{ keys = { gyl = "line" } }')
    c.map_operator("gy")
    c.open({ "  two words" })

    c.press("gyl")

    eq({ "  two words\n", "V" }, { c.text(), c.regtype() })
  end)

  t.it("p pastes the jar's copy instead of the previous yank", function()
    c.setup('{ keys = { Y = "line" } }')
    c.open({ "one", "  two words" })
    c.press("yy", "jY")

    c.press("ggp")

    eq({ "one", "  two words", "  two words" }, n.api.nvim_buf_get_lines(0, 0, -1, false))
  end)

  t.it("flash.operator = false leaves the operator's motion unhighlighted", function()
    c.setup("{ flash = { operator = false, timeout = 10000 } }")
    c.map_operator("gy")
    c.open({ "two words" })
    local screen = c.flash_screen()

    c.press("gyiw")

    eq("two", c.text())
    screen:expect({ any = "%^two words", none = "{99:", timeout = 100 })
  end)

  t.it("disable drops a copy that the operator started and no yank finished", function()
    c.setup()
    c.map_operator("gy")
    c.open({ "one" })
    c.press("gy")

    n.exec_lua([[require("pantry.clipboard").disable()]])
    c.press("iw")

    eq({}, c.notices())
  end)

  t.it("cancelling the operator does not announce the next unrelated yank", function()
    c.setup()
    c.map_operator("gy")
    c.open({ "one" })

    c.press("gy", "<Esc>", '"+yy')

    eq({}, c.notices())
  end)

  t.it("setup drops a pending operator from the previous configuration", function()
    c.setup()
    c.map_operator("gy")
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

  t.it("turning the jar off gives Y back Neovim's copy to the line end", function()
    n.command("nnoremap Y y$")
    c.setup('{ keys = { Y = "line_end" } }')
    n.exec_lua([[require("pantry").setup({ clipboard = { enabled = false } })]])
    c.open({ "one two" }, { 1, 4 })

    c.press("Y")

    eq("two", n.fn.getreg('"'))
  end)
end)
