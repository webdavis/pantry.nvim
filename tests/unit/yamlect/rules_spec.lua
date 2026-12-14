local t = require("test.testutil")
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
  t.it("stops at the first match even if it names plain YAML", function()
    local compiled, problems = make_sut({
      { glob = "docs/*.yml", type = yaml },
      { glob = "**/*.yml", type = kubernetes },
    })

    local name, index = rules.match(compiled, { path = "docs/example.yml" })

    eq("yaml", name)
    eq(1, index)
    eq({}, problems)
  end)

  t.it("matches the entire root-relative path", function()
    local compiled = make_sut({
      { glob = "*.yml", type = yaml },
      { glob = "**/*.yml", type = kubernetes },
    })

    local name, index = rules.match(compiled, { path = "ops/a.yml" })

    eq("kubernetes", name)
    eq(2, index)
  end)

  t.it("matches globs case-sensitively", function()
    local compiled = make_sut({ { glob = "Chart.yaml", type = kubernetes } })

    local name, index = rules.match(compiled, { path = "chart.yaml" })

    eq(nil, name)
    eq(nil, index)
  end)

  t.it("treats a rule without a glob as a catch-all", function()
    local compiled = make_sut({ { type = kubernetes } })

    local name, index = rules.match(compiled, { path = "deeply/nested/a.yaml" })

    eq("kubernetes", name)
    eq(1, index)
  end)

  t.it("matches a file of another name only with a rule that has any_name", function()
    local compiled = make_sut({
      { type = yaml },
      { glob = "inventory/*", type = yaml },
      { glob = "inventory/*", type = kubernetes, any_name = true },
    })

    local name, index = rules.match(compiled, { path = "inventory/production" })

    eq("kubernetes", name)
    eq(3, index)
  end)
end)
