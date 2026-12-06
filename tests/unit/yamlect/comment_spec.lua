local t = require("test.testutil")
local catalog = require("pantry.yamlect.catalog")
local comment = require("pantry.yamlect.comment")
local eq = t.eq

local make_sut = function(extra)
  local types = assert(catalog.new(extra))
  return function(lines)
    return comment.read(lines, types)
  end
end

t.describe("yamlect header comment", function()
  t.it("reads a directive alongside schema and editor modelines", function()
    local read = make_sut()
    local lines = {
      "# yaml-language-server: $schema=https://example.com/schema.json",
      "  # code: language=ansible",
      "  ",
      "--- # document start",
      "  # yamlect:  helm.values  ",
      "image: app",
    }

    local name, problem = read(lines)

    eq("helm.values", name)
    eq(nil, problem)
  end)

  t.it("reads a directive in a CRLF header", function()
    local read = make_sut()
    local lines = { "\r", "---\r", "# yamlect: helm.values\r" }

    local name = read(lines)

    eq("helm.values", name)
  end)

  t.it("uses the first directive even when it forces plain YAML", function()
    local read = make_sut()
    local lines = { "---", "# yamlect: yaml", "# yamlect: ansible.playbook" }

    local name = read(lines)

    eq("yaml", name)
  end)

  t.it("accepts a custom type registered in the injected catalog", function()
    local read = make_sut({ ["acme.edge-config"] = {} })
    local lines = { "# yamlect: acme.edge-config" }

    local name = read(lines)

    eq("acme.edge-config", name)
  end)

  t.it("does not search beyond the first content line", function()
    local read = make_sut()

    for _, content in ipairs({ "value: true", "--- value: true", "%YAML 1.2", "..." }) do
      local name, problem = read({ "# introductory comment", content, "# yamlect: yaml" })

      eq({ content }, { content, name, problem })
    end
  end)

  t.it("returns no override for ordinary leading comments", function()
    local read = make_sut()
    local lines = { "", "# yamlect-docs: https://example.com", "---", "# yamlect is useful here", "# yamlect" }

    local name, problem = read(lines)

    eq(nil, name)
    eq(nil, problem)
  end)

  t.it("returns the first valid type and all problems before it", function()
    local read = make_sut()
    local lines = {
      "---",
      "# yamlect:",
      "# yamlect: ansible..playbook",
      "# yamlect: helm.values",
      "# yamlect: unknown",
    }

    local name, problems = read(lines)

    eq("helm.values", name)
    eq(2, #problems)
    eq(2, problems[1].lnum)
    eq(3, problems[2].lnum)
    eq(true, problems[1].message:find("choose", 1, true) ~= nil)
    eq(true, problems[2].message:find("ansible: choose", 1, true) ~= nil)
  end)

  t.it("reports unknown types and namespace-only names at the relevant level", function()
    local read = make_sut()

    for _, directive in ipairs({ "# yamlect: helm.valus", "# yamlect: helm" }) do
      local name, problems = read({ "# explanation", "", directive, "body: value", "# yamlect: yaml" })

      eq(nil, name)
      eq(1, #problems)
      eq(3, problems[1].lnum)
      eq(true, problems[1].message:find("helm: choose chart, template, values", 1, true) ~= nil)
    end
  end)
end)
