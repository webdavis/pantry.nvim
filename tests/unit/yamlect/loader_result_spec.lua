local t = require("test.testutil")
local loader = require("pantry.yamlect.loader")
local eq = t.eq

local path = "/project/.yamlect.lua"
local function make_sut(status, types)
  return function(text)
    return loader.load(text, path, types or {}, status or function()
      return "trusted"
    end)
  end
end

t.describe("yamlect project rules loader", function()
  local invalid_results = {
    "return",
    "return 'yaml'",
    "return { type = 'yaml' }",
    "return { [2] = {} }",
    "return setmetatable({}, {})",
  }
  for _, text in ipairs(invalid_results) do
    t.it("rejects a non-list result: " .. text, function()
      local load_rules = make_sut()

      local list, problem = load_rules(text)

      eq(nil, list)
      eq("expected a plain list of rules", problem)
    end)
  end
end)
