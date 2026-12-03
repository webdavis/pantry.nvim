local Helpers = require("tests.helpers")
local child, hooks = Helpers.new_child()
local j = Helpers.jumping(child)
local eq = MiniTest.expect.equality

local T = MiniTest.new_set({ hooks = hooks })

local conflict = { "a", "<<<<<<< HEAD", "b", ">>>>>>> branch" }

T["pantry.setup turns jumps on"] = function()
  child.lua([[require("pantry").setup({ jumps = {} })]])
  j.open("text", conflict)
  j.at(1)
  eq(j.press("]n"), 2)
end

T["a key set to false keeps Neovim's meaning"] = function()
  child.lua([[require("pantry.jumps").setup({ keys = { ["]n"] = false } })]])
  j.open("text", conflict)
  j.at(1)
  eq(j.press("]n"), 1)
end

T["a key set to false leaves its partner on"] = function()
  child.lua([[require("pantry.jumps").setup({ keys = { ["]n"] = false } })]])
  j.open("text", conflict)
  j.at(4)
  eq(j.press("[n"), 2)
end

T["a key that moves by itself turns off the same way"] = function()
  child.lua([[require("pantry.jumps").setup({ keys = { ["]P"] = false } })]])
  eq(child.fn.maparg("]P", "n"), "")
  eq(child.fn.maparg("[P", "n") ~= "", true)
end

T["a later setup removes a key it turns off, and disable() removes the rest"] = function()
  child.lua([[require("pantry.jumps").setup()]])
  child.lua([[require("pantry.jumps").setup({ keys = { ["]n"] = false } })]])
  eq({ child.fn.maparg("]n", "n"), child.fn.maparg("[n", "n") ~= "" }, { "", true })
  eq(child.lua_get([[require("pantry.jumps").is_enabled()]]), true)
  child.lua([[require("pantry.jumps").disable()]])
  eq({ child.fn.maparg("[n", "n"), child.fn.maparg("]m", "x") }, { "", "" })
  eq(child.lua_get([[require("pantry.jumps").is_enabled()]]), false)
end

T["checkhealth pantry lists jumps"] = function()
  child.lua([[require("pantry").setup({ jumps = {} })]])
  child.cmd("checkhealth pantry")
  local report = table.concat(child.api.nvim_buf_get_lines(0, 0, -1, false), "\n")
  eq(report:find("jumps is on", 1, true) ~= nil, true)
end

T["setup() names a keys option of the wrong type"] = function()
  MiniTest.expect.error(function()
    child.lua([[require("pantry.jumps").setup({ keys = { ["]n"] = 0 } })]])
  end, 'pantry%.jumps%.keys%["%]n"%]: expected boolean, got number')
end

return T
