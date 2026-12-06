local t = require("test.testutil")
local catalog = require("pantry.yamlect.catalog")
local loader = require("pantry.yamlect.loader")
local rules = require("pantry.yamlect.rules")
local trust = require("pantry.yamlect.trust")

local function make_sut(read, notice)
  local saved = ""
  local store = trust.new({
    read = function()
      return saved
    end,
    write = function(contents)
      saved = contents
      return true
    end,
  })
  local source = require("pantry.yamlect.project_rules").new({
    store = store,
    catalog = assert(catalog.new()),
    load = loader.load,
    compile = rules.compile,
    read = read,
    notice = notice,
  })
  return source, store
end

t.describe("yamlect project rules source", function()
  t.it("reuses a trusted rule closure until the trusted text changes", function()
    local project = { path = "/repo/.yamlect.lua" }
    local text = [[
      local is = ...
      local calls = 0
      return {{ type = function()
        calls = calls + 1
        return calls == 1 and is.gitlab or is.kubernetes
      end }}
    ]]
    local source, store = make_sut(function()
      return text
    end)
    assert(store.trust(project.path, text))
    local file = { path = "deploy.yml" }

    local first = rules.match(source.get(project), file)
    local second = rules.match(source.get(project), file)
    text = text .. "-- change\n"
    assert(store.trust(project.path, text))
    local third = rules.match(source.get(project), file)

    t.eq({ "gitlab", "kubernetes", "gitlab" }, { first, second, third })
  end)

  t.it("never reuses previously trusted rules after an outside edit", function()
    local project = { path = "/repo/.yamlect.lua" }
    local text = "local is = ...; return {{ type = is.gitlab }}"
    local source, store = make_sut(function()
      return text
    end)
    assert(store.trust(project.path, text))
    local before = rules.match(source.get(project), { path = "deploy.yml" })

    text = "local is = ...; return {{ type = is.kubernetes }}"
    local compiled, state = source.get(project)

    t.eq("gitlab", before)
    t.eq("untrusted", state)
    t.eq(nil, compiled)
  end)
end)
