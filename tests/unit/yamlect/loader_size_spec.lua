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
  t.it("refuses oversized text before parsing", function()
    local load_rules = make_sut()
    local text = ")" .. string.rep(" ", 1024 * 1024)

    local list, problem = load_rules(text)

    eq(nil, list)
    eq("project rules exceed 1 MiB", problem)
  end)

  t.it("accepts a text file of exactly 1 MiB", function()
    local load_rules = make_sut()
    local code = "return {}"
    local text = code .. string.rep(" ", 1024 * 1024 - #code)

    local list, problem = load_rules(text)

    eq({}, list)
    eq(nil, problem)
  end)
end)
