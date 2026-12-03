local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local j = Helpers.jumping()
local eq = t.eq

local python = { "class A:", "    def f(self):", "        pass", "", "class B:", "    pass" }

local from = function(row, keys)
  j.open("python", python)
  j.at(row)
  Helpers.type_keys(keys)
  return n.api.nvim_win_get_cursor(0)
end

t.describe("jumps classes", function()
  Helpers.jumps_child()

  t.it("]c goes to the next class start", function()
    eq({ 5, 0 }, from(4, "]c"))
  end)

  t.it("[c goes to the previous class start", function()
    eq({ 2, 4 }, from(4, "[c"))
  end)

  t.it("]C goes to the next class end", function()
    eq({ 6, 7 }, from(4, "]C"))
  end)

  t.it("[C goes to the previous class end", function()
    eq({ 3, 11 }, from(4, "[C"))
  end)

  t.it("in a diff window ]c and [c go to the next and previous change", function()
    j.open("text", { "a", "b", "c", "d", "e" })
    n.command("diffthis | vnew | diffthis")
    n.api.nvim_buf_set_lines(0, 0, -1, false, { "a", "X", "c", "d", "Y" })
    n.command("diffupdate")
    j.at(1)
    eq(2, j.press("]c"))
    eq(5, j.press("]c"))
    eq(2, j.press("[c"))
  end)

  t.it("without nvim-treesitter-textobjects the keys stay put", function()
    n.exec_lua([[package.preload["nvim-treesitter-textobjects.move"] = function() error("not installed") end]])
    eq({ 4, 0 }, from(4, "]c"))
  end)
end)
