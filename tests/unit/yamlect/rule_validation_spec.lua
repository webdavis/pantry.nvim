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
  for _, list in ipairs({ { glob = "*.yml", type = yaml }, { [2] = { type = yaml } }, "yaml" }) do
    t.it("rejects a non-list of rules: " .. vim.inspect(list), function()
      local compiled, problems = make_sut(list)

      local name = rules.match(compiled, { path = "a.yml" })

      eq(nil, name)
      eq({ { message = "expected a plain list of rules" } }, problems)
    end)
  end

  t.it("rejects a list carrying a metatable", function()
    local _, problems = make_sut(setmetatable({ { type = yaml } }, {}))

    eq({ { message = "expected a plain list of rules" } }, problems)
  end)

  for _, glob in ipairs({ "/ops/*.yml", "./ops/*.yml" }) do
    t.it("rejects a non-root-relative glob: " .. glob, function()
      local _, problems = make_sut({ { glob = glob, type = yaml } })

      eq(
        { { index = 1, field = "glob", message = "expected a root-relative glob without / or ./ at the start" } },
        problems
      )
    end)
  end

  t.it("reports a malformed glob without an internal source location", function()
    local _, problems = make_sut({ { glob = "[", type = yaml } })

    eq({ { index = 1, field = "glob", message = "Invalid glob: [" } }, problems)
  end)

  local invalid = {
    { "non-table rule", false, nil, "expected a table" },
    { "unknown key", { type = yaml, pattern = "*.yml" }, "pattern", "unknown rule key" },
    { "non-string glob", { type = yaml, glob = false }, "glob", "expected a string" },
    { "invalid glob", { type = yaml, glob = "[" }, "glob", "Invalid glob" },
    { "unknown type", { type = "yamll" }, "type", "expected a type (yaml, kubernetes)" },
    { "missing type", {}, "type", "expected a type (yaml, kubernetes)" },
    { "non-boolean any_name", { glob = "*", type = yaml, any_name = 1 }, "any_name", "expected a boolean" },
    { "any_name without a glob", { type = yaml, any_name = true }, "any_name", "expected a glob with any_name" },
  }
  for _, example in ipairs(invalid) do
    t.it("skips a " .. example[1] .. " without dropping or renumbering later rules", function()
      local compiled, problems = make_sut({ example[2], { type = kubernetes } })

      local name, index = rules.match(compiled, { path = "site.yml" })

      eq("kubernetes", name)
      eq(2, index)
      eq(1, #problems)
      eq(1, problems[1].index)
      eq(example[3], problems[1].field)
      eq(true, problems[1].message:find(example[4], 1, true) ~= nil)
    end)
  end

  t.it("reports all invalid rules in source order", function()
    local _, problems = make_sut({ { type = "wrong" }, { type = yaml }, { glob = false, type = yaml } })

    eq({
      { index = 1, field = "type", message = "expected a type (yaml, kubernetes)" },
      { index = 3, field = "glob", message = "expected a string" },
    }, problems)
  end)
end)
