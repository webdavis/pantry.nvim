local t = require("test.testutil")

local make_sut

t.describe("sticky-context Lua coverage", function()
  t.it("ignores missed prefixes of covered expressions but not an uncalled nested function", function()
    local unmeasured = make_sut()
    local source = [[local answer = vim
  .fn.getenv("HOME")
local callback = function()
  return false
end
return answer]]
    local lines = { [1] = false, [2] = true, [3] = false, [4] = true, [6] = false }

    local ignore = unmeasured(source, lines)

    t.eq({ true, false, false }, { ignore(1, 6), ignore(3, 6), ignore(6, 6) })
  end)
end)

make_sut = function()
  return require("pantry.sticky-context.read.coverage_lua").new({
    root = function(source)
      return vim.treesitter.get_string_parser(source, "lua"):parse()[1]:root()
    end,
  })
end
