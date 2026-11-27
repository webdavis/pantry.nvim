local Helpers = require("tests.helpers")
local child, hooks = Helpers.new_child()
local e = Helpers.editing(child)
local eq = MiniTest.expect.equality

local T = MiniTest.new_set({ hooks = hooks })

T["setup() with no options maps every key"] = function()
  child.lua([[require("pantry.rsi").setup()]])
  child.type_keys(":abc", "<C-b>")
  eq(e.cmdline(), { "abc", 3 })
end

T["a later setup starts with an empty kill ring"] = function()
  child.lua([[require("pantry.rsi").setup()]])
  child.type_keys(":old kill", "<C-u>", "<Esc>")
  child.lua([[require("pantry.rsi").setup()]])
  child.type_keys(":x", "<C-y>")
  eq(e.cmdline(), { "x", 2 })
end

T["a key set to false keeps Neovim's meaning in both modes"] = function()
  child.lua([[require("pantry.rsi").setup({ keys = { ["<C-k>"] = false } })]])
  e.lines({ "abc" })
  child.type_keys("0i", "<C-k>", "e:", "<Esc>")
  eq(e.line(), "ëabc")
  child.type_keys(":abc", "<C-a>", "<C-k>", "e:")
  eq(e.cmdline(), { "ëabc", 3 })
end

T["a key set to false leaves the other keys on"] = function()
  child.lua([[require("pantry.rsi").setup({ keys = { ["<C-k>"] = false } })]])
  child.type_keys(":abc", "<C-b>")
  eq(e.cmdline(), { "abc", 3 })
end

T["a later setup removes a key it turns off, and disable() removes the rest"] = function()
  child.lua([[require("pantry.rsi").setup()]])
  child.lua([[require("pantry.rsi").setup({ keys = { ["<C-b>"] = false } })]])
  eq({ child.fn.maparg("<C-b>", "c"), child.fn.maparg("<C-f>", "c") ~= "" }, { "", true })
  eq(child.lua_get([[require("pantry.rsi").is_enabled()]]), true)
  child.lua([[require("pantry.rsi").disable()]])
  eq(child.fn.maparg("<C-f>", "c"), "")
  eq(child.lua_get([[require("pantry.rsi").is_enabled()]]), false)
end

T["disable() leaves a key the user mapped over"] = function()
  child.lua([[require("pantry.rsi").setup()]])
  child.cmd("cnoremap <C-a> <Home>")
  child.lua([[require("pantry.rsi").disable()]])
  eq(child.fn.maparg("<C-a>", "c"), "<Home>")
end

T["setup() names a keys option of the wrong type and maps nothing"] = function()
  MiniTest.expect.error(function()
    child.lua([[require("pantry.rsi").setup({ keys = { ["<C-b>"] = "no" } })]])
  end, 'pantry%.rsi%.keys%["<C%-b>"%]: expected boolean, got string')
  MiniTest.expect.error(function()
    child.lua([[require("pantry.rsi").setup({ keys = false })]])
  end, "pantry%.rsi%.keys: expected table, got boolean")
  eq(child.fn.maparg("<C-f>", "c"), "")
end

return T
