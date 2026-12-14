local t = require("test.testutil")
local catalog = require("pantry.yamlect.catalog")
local rules = require("pantry.yamlect.rules")
local eq = t.eq

local yaml, kubernetes = {}, {}
local function resolve(value)
  if value == yaml then
    return "yaml"
  end
  if value == kubernetes then
    return "kubernetes"
  end
  return nil, "expected a type (yaml, kubernetes)"
end

local function make_sut(list, option_path)
  return rules.compile(list, resolve, option_path)
end

t.describe("yamlect rules", function()
  t.it("reports the full option path and the catalog's type diagnostic in strict mode", function()
    local types = assert(catalog.new())
    local list = { { type = types.types.yaml }, { type = "wrong" } }
    local _, expected = types:name("wrong")

    local ok, problem = pcall(rules.compile, list, function(value)
      return types:name(value)
    end, "pantry.yamlect.rules")

    eq(false, ok)
    eq("pantry.yamlect.rules[2].type: " .. expected, problem)
  end)

  t.it("reports the full option path and the clean glob diagnostic in strict mode", function()
    local list = { { type = yaml }, { type = kubernetes, glob = "[" } }

    local ok, problem = pcall(make_sut, list, "pantry.yamlect.rules")

    eq(false, ok)
    eq("pantry.yamlect.rules[2].glob: Invalid glob: [", problem)
  end)

  t.it("reports the full option path of an invalid any_name in strict mode", function()
    local list = { { type = yaml }, { glob = "inventory/*", type = kubernetes, any_name = "yes" } }

    local ok, problem = pcall(make_sut, list, "pantry.yamlect.rules")

    eq(false, ok)
    eq("pantry.yamlect.rules[2].any_name: expected a boolean", problem)
  end)

  t.it("accepts any_name on a rule with a glob", function()
    local _, problems = make_sut({ { glob = "inventory/*", type = kubernetes, any_name = false } })

    eq({}, problems)
  end)
end)
