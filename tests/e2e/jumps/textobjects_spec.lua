local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local j = Helpers.jumping()
local e = Helpers.editing()
local eq = t.eq

local lua = {
  "local function f(a, b)",
  "  -- note",
  "  for i = 1, a do",
  "    if i > b then",
  "      local x = i",
  "    end",
  "  end",
  "end",
  "",
  "local function g(c)",
  "  return c",
  "end",
}

local from = function(row, keys)
  j.open("lua", lua)
  j.at(row)
  Helpers.type_keys(keys)
  return n.api.nvim_win_get_cursor(0)
end

local moves = {
  { "]m", 9, { 10, 0 } },
  { "[m", 9, { 3, 2 } },
  { "]M", 9, { 11, 9 } },
  { "[M", 9, { 8, 2 } },
  { "]l", 1, { 3, 2 } },
  { "[l", 9, { 4, 4 } },
  { "]L", 1, { 6, 6 } },
  { "[L", 9, { 7, 4 } },
  { "]s", 1, { 3, 2 } },
  { "[s", 9, { 8, 2 } },
  { "]z", 9, { 10, 0 } },
  { "[z", 9, { 8, 2 } },
  { "]k", 1, { 4, 4 } },
  { "[k", 9, { 6, 6 } },
  { "]v", 1, { 5, 12 } },
  { "[v", 9, { 5, 12 } },
  { "],", 1, { 1, 17 } },
  { "[,", 9, { 1, 20 } },
  { "]3", 1, { 2, 2 } },
  { "[3", 9, { 2, 2 } },
}

t.describe("jumps textobjects", function()
  Helpers.jumps_child()

  for _, move in ipairs(moves) do
    local keys, row, target = unpack(move)
    t.it(("%s from line %d goes to %d:%d"):format(keys, row, target[1], target[2]), function()
      eq(target, from(row, keys))
    end)
  end

  t.it("a count repeats the move", function()
    eq({ 10, 0 }, from(1, "2]m"))
  end)

  t.it("the plugin can repeat a textobject move after jumps is disabled", function()
    from(1, "]m")

    n.exec_lua([[
      require("pantry.jumps").disable()
      require("nvim-treesitter-textobjects.repeatable_move").repeat_last_move_next()
    ]])

    eq({ 10, 0 }, n.api.nvim_win_get_cursor(0))
  end)

  t.it("the plugin can turn off textobject jump list entries", function()
    n.exec_lua([[require("nvim-treesitter-textobjects").setup({ move = { set_jumps = false } })]])
    j.open("lua", lua)
    j.at(9)
    n.command("clearjumps")

    j.press("]m")

    eq({}, n.fn.getjumplist()[1])
  end)

  t.it("visual ]m extends the selection to the next function", function()
    from(9, "v]md")
    eq("ocal function g(c)", e.buffer()[9])
  end)

  t.it("d]3 deletes through the first character of the next comment", function()
    from(1, "d]3")
    eq("- note", e.buffer()[1])
  end)

  t.it("a counted operator motion sees a comment added when it enters Visual mode", function()
    j.open("lua", { "local x = 0", "-- first", "local y = 1" })
    j.at(1)
    n.exec_lua([[
      vim.api.nvim_create_autocmd("ModeChanged", {
        pattern = "*:v",
        once = true,
        callback = function()
          vim.api.nvim_buf_set_lines(0, -1, -1, false, { "-- second" })
        end,
      })
    ]])

    Helpers.type_keys("y2]3")

    eq("local x = 0\n-- first\nlocal y = 1\n-", n.fn.getreg('"'))
  end)
end)
