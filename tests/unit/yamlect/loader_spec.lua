local t = require("test.testutil")
local loader = require("pantry.yamlect.loader")
local eq = t.eq

local path = "/project/.yamlect.lua"
local function make_sut(types)
  return function(text)
    return loader.load(text, path, types or {})
  end
end

t.describe("yamlect project rules loader", function()
  t.it("gives the chunk the types as its only argument", function()
    local text = [[
      assert(select("#", ...) == 1)
      local is = ...
      return { { type = is.kubernetes } }
    ]]
    local kubernetes = {}
    local load_rules = make_sut({ kubernetes = kubernetes })

    local list, problem = load_rules(text)

    eq(nil, problem)
    eq(true, rawequal(kubernetes, list[1].type))
  end)

  t.it("keeps global assignments in the chunk environment", function()
    local load_rules = make_sut()
    local previous = _G.yamlect_test_global

    local list = load_rules([[
      yamlect_test_global = string.lower("YAML")
      return { { type = yamlect_test_global } }
    ]])
    local outside = _G.yamlect_test_global
    _G.yamlect_test_global = previous

    eq({ { type = "yaml" } }, list)
    eq(previous, outside)
  end)

  t.it("refuses bytecode even when trusted", function()
    local load_rules = make_sut()
    local bytecode = string.dump(function()
      return {}
    end)

    local list, problem = load_rules(bytecode)

    eq(nil, list)
    eq("string", type(problem))
  end)

  t.it("reports syntax errors with the rules file's path", function()
    local load_rules = make_sut()

    local list, problem = load_rules(")")

    eq(nil, list)
    eq(true, problem:find(path .. ":1:", 1, true) ~= nil)
  end)

  t.it("reports errors raised while running the chunk", function()
    local load_rules = make_sut()

    local list, problem = load_rules("error('broken project rules', 0)")

    eq(nil, list)
    eq("broken project rules", problem)
  end)

  t.it("reports a non-string error raised by the chunk", function()
    local load_rules = make_sut()

    local list, problem = load_rules("error({}, 0)")

    eq(nil, list)
    eq("Lua code raised a non-string error", problem)
  end)

  t.it("stops a loop in the chunk", function()
    local load_rules = make_sut()

    local list, problem = load_rules("while true do end")

    eq(nil, list)
    eq("step limit exceeded", problem)
  end)
end)
