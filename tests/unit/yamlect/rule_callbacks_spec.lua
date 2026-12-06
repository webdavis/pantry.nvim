local t = require("test.testutil")
local loader = require("pantry.yamlect.loader")
local rules = require("pantry.yamlect.rules")
local eq = t.eq

local yaml, kubernetes = {}, {}
local function make_sut(list)
  local compiled = rules.compile(list, function(value)
    if value == yaml then
      return "yaml"
    end
    if value == kubernetes then
      return "kubernetes"
    end
    return nil, "expected a type (yaml, kubernetes)"
  end)
  return function(file)
    return rules.match(compiled, file)
  end
end

t.describe("yamlect function rules", function()
  t.it("selects a type from the file's path, root and lines", function()
    local match = make_sut({
      {
        type = function(file)
          if file.path == "ops/a.yml" and file.root == "/project" and file.lines[1] == "apiVersion: v1" then
            return kubernetes
          end
        end,
      },
      { type = yaml },
    })
    local file = { path = "ops/a.yml", root = "/project", lines = { "apiVersion: v1" } }

    local name, index, problems = match(file)

    eq("kubernetes", name)
    eq(1, index)
    eq(nil, problems)
  end)

  t.it("does not run a function whose glob misses", function()
    local match = make_sut({
      {
        glob = "other/*.yml",
        type = function()
          error("must not run", 0)
        end,
      },
      { type = yaml },
    })

    local name, index, problems = match({ path = "ops/a.yml" })

    eq("yaml", name)
    eq(2, index)
    eq(nil, problems)
  end)

  t.it("continues when a function returns nothing", function()
    local match = make_sut({
      { type = function() end },
      { type = yaml },
    })

    local name, index, problems = match({ path = "a.yml" })

    eq("yaml", name)
    eq(2, index)
    eq(nil, problems)
  end)

  t.it("reports a callback error and continues", function()
    local match = make_sut({
      {
        type = function()
          error("broken detector", 0)
        end,
      },
      { type = yaml },
    })

    local name, index, problems = match({ path = "a.yml" })

    eq("yaml", name)
    eq(2, index)
    eq({ { index = 1, field = "type", message = "broken detector" } }, problems)
  end)

  t.it("reports a callback's rejected return value and continues", function()
    local match = make_sut({
      {
        type = function()
          return false
        end,
      },
      { type = yaml },
    })

    local name, index, problems = match({ path = "a.yml" })

    eq("yaml", name)
    eq(2, index)
    eq({ { index = 1, field = "type", message = "expected a type (yaml, kubernetes)" } }, problems)
  end)

  t.it("reports a rejected result from a native Lua function and continues", function()
    local match = make_sut({ { type = type }, { type = yaml } })

    local name, index, problems = match({ path = "a.yml" })

    eq("yaml", name)
    eq(2, index)
    eq({ { index = 1, field = "type", message = "expected a type (yaml, kubernetes)" } }, problems)
  end)

  t.it("stops a loop in a callback from the trusted file and continues", function()
    local list = assert(loader.load(
      [[
      local is = ...
      return { { type = function() while true do end end }, { type = is.yaml } }
    ]],
      "/project/.yamlect.lua",
      { yaml = yaml },
      function()
        return "trusted"
      end
    ))
    local match = make_sut(list)

    local name, index, problems = match({ path = "a.yml" })

    eq("yaml", name)
    eq(2, index)
    eq({ { index = 1, field = "type", message = "step limit exceeded" } }, problems)
  end)

  t.it("isolates callback edits to the file path and root", function()
    local match = make_sut({
      {
        type = function(file)
          file.path = nil
          file.root = "/other"
        end,
      },
      {
        glob = "ops/*.yml",
        type = function(file)
          if file.path == "ops/site.yml" and file.root == "/project" then
            return kubernetes
          end
        end,
      },
    })
    local file = { path = "ops/site.yml", root = "/project", lines = {} }

    local name, index = match(file)

    eq("kubernetes", name)
    eq(2, index)
  end)

  t.it("isolates callback edits to the file's lines", function()
    local match = make_sut({
      {
        type = function(file)
          table.remove(file.lines, 1)
        end,
      },
      {
        type = function(file)
          if file.lines[1] == "apiVersion: v1" then
            return kubernetes
          end
        end,
      },
    })
    local file = { path = "site.yml", root = "/project", lines = { "apiVersion: v1" } }

    local name, index = match(file)

    eq("kubernetes", name)
    eq(2, index)
  end)

  t.it("reports non-string callback errors without blocking later rules", function()
    local match = make_sut({
      {
        type = function()
          error({}, 0)
        end,
      },
      { type = yaml },
    })

    local name, index, problems = match({ path = "a.yml" })

    eq("yaml", name)
    eq(2, index)
    eq({ { index = 1, field = "type", message = "Lua code raised a non-string error" } }, problems)
  end)
end)
