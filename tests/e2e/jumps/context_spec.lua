local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local j = Helpers.jumping()
local eq = t.eq

local nested = function()
  local lines = { "local function outer()", "  for i = 1, 3 do" }
  for row = 3, 60 do
    lines[row] = "    print(i)"
  end
  vim.list_extend(lines, { "  end", "end" })
  j.open("lua", lines)
  j.at(45)
  n.command("normal! zt")
  j.at(50)
end

t.describe("jumps context", function()
  Helpers.jumps_child()

  t.it("[[ goes up to the context header", function()
    nested()
    eq(2, j.press("[["))
  end)

  t.it("a count goes up more headers", function()
    nested()
    eq(1, j.press("2[["))
  end)

  t.it("<C-o> returns to where [[ started", function()
    nested()
    j.press("[[")
    eq(50, j.press("<C-o>"))
  end)

  t.it("[[ stays put outside every block", function()
    j.open("lua", { "local a = 1", "local b = 2" })
    j.at(2)
    eq(2, j.press("[["))
  end)

  t.it("a buffer-local [[ from another plugin still wins", function()
    nested()
    n.exec_lua([[vim.keymap.set("n", "[[", "<Cmd>let g:other = 1<CR>", { buffer = true })]])
    eq(50, j.press("[["))
    eq(1, n.api.nvim_get_var("other"))
  end)

  t.it("]] goes to the last line of the block the cursor is in", function()
    nested()
    eq(61, j.press("]]"))
  end)

  t.it("]] ends the inner block when the cursor is on its opening line", function()
    j.open("lua", { "local function outer()", "  if true then", "    go()", "  end", "end" })
    n.api.nvim_win_set_cursor(0, { 2, 5 })

    local line = j.press("]]")

    eq(4, line)
  end)

  t.it("a count takes ]] to the end of an outer block", function()
    nested()
    eq(62, j.press("2]]"))
  end)

  t.it("counts a Ruby lambda and its body as one context", function()
    n.api.nvim_set_var("no_plugin_maps", 1)
    j.open("ruby", { "def render", "  -> do", "    paint", "  end", "end" })
    n.api.nvim_win_set_cursor(0, { 3, 4 })

    local first = j.press("2[[")
    n.api.nvim_win_set_cursor(0, { 3, 4 })
    local last = j.press("2]]")

    eq({ 1, 5 }, { first, last })
  end)
end)
