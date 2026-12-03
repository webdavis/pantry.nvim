local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local f = Helpers.focusing()
local eq = t.eq

local LUA = { "local function f(x)", "  if x then", "    print(x)", "  end", "end" }

local lit = function()
  return n.exec_lua([[return require("pantry.focus").lit(0)]])
end

local count_events = function()
  n.exec_lua([[
    _G.focus_events = 0
    vim.api.nvim_create_autocmd("User", {
      pattern = "PantryFocus",
      callback = function()
        _G.focus_events = _G.focus_events + 1
      end,
    })
  ]])
end

t.describe("focus lit block", function()
  Helpers.new_child()

  t.it("names the first and last line of the lit block", function()
    n.exec_lua([[require("pantry.focus").setup()]])
    f.open("lua", LUA)
    f.at(3)
    f.call("enable")

    Helpers.type_keys("<M-o>")

    eq({ first = 1, last = 5 }, lit())
  end)

  t.it("names no block while focus is off", function()
    n.exec_lua([[require("pantry.focus").setup()]])
    f.open("lua", LUA)
    f.at(3)

    local found = lit()

    eq(vim.NIL, found)
  end)

  t.it("tells other jars when the lit block changes", function()
    n.exec_lua([[require("pantry.focus").setup()]])
    f.open("lua", LUA)
    f.at(3)
    f.call("enable")
    count_events()

    Helpers.type_keys("<M-o>")

    eq(1, n.exec_lua("return _G.focus_events"))
  end)

  t.it("tells other jars when focus turns off", function()
    n.exec_lua([[require("pantry.focus").setup()]])
    f.open("lua", LUA)
    f.call("enable")
    count_events()

    f.call("disable")

    eq(1, n.exec_lua("return _G.focus_events"))
  end)
end)
