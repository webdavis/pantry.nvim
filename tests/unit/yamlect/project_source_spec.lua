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
      ---@type pantry.yamlect.Types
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

    local first = rules.match(source.get(project, "deploy.yml"), file)
    local second = rules.match(source.get(project, "deploy.yml"), file)
    text = text .. "-- change\n"
    assert(store.trust(project.path, text))
    local third = rules.match(source.get(project, "deploy.yml"), file)

    t.eq({ "gitlab", "kubernetes", "gitlab" }, { first, second, third })
  end)

  t.it("never reuses previously trusted rules after an outside edit", function()
    local project = { path = "/repo/.yamlect.lua" }
    local text = "local is = ...; return {{ type = is.gitlab }}"
    local source, store = make_sut(function()
      return text
    end)
    assert(store.trust(project.path, text))
    local before = rules.match(source.get(project, "deploy.yml"), { path = "deploy.yml" })

    text = "local is = ...; return {{ type = is.kubernetes }}"
    local compiled, state = source.get(project, "deploy.yml")

    t.eq("gitlab", before)
    t.eq("untrusted", state)
    t.eq(nil, compiled)
  end)

  t.it("preserves good rules and reports skipped rules only once for the same text", function()
    local project = { path = "/repo/.yamlect.lua" }
    local text = 'local is = ...; return {{ type = "typo" }, { type = is.gitlab }}'
    local notices = {}
    local source, store = make_sut(function()
      return text
    end, function(path, problems)
      notices[#notices + 1] = { path, problems[1].index }
    end)
    assert(store.trust(project.path, text))

    local compiled, _, problems = source.get(project, "deploy.yml")
    source.get(project, "deploy.yml")

    t.eq("gitlab", rules.match(compiled, { path = "deploy.yml" }))
    t.matches("expected a yamlect type", problems[1].message)
    t.eq({ { project.path, 1 } }, notices)
  end)

  t.it("reports when it cannot read the trust store", function()
    local notice
    local source = require("pantry.yamlect.project_rules").new({
      store = trust.new({
        trusted_folders = { "/repo" },
        read = function()
          return nil, "permission denied"
        end,
      }),
      read = function()
        return ") invalid Lua must not be parsed"
      end,
      notice = function(_, problems)
        notice = problems[1].message
      end,
    })

    local compiled, state, problems = source.get({ path = "/repo/.yamlect.lua" }, "deploy.yml")

    t.eq(nil, compiled)
    t.eq("blocked", state)
    t.matches("could not read yamlect trust store: permission denied", problems[1].message)
    t.eq(problems[1].message, notice)
  end)

  local broken = {
    { "a project file that cannot be read", nil },
    { "skipped project rules", 'local is = ...; return {{ type = "typo" }}' },
  }
  for _, example in ipairs(broken) do
    t.it("gives no notice about " .. example[1] .. " for README.md, then one for a.yml", function()
      local project = { path = "/repo/.yamlect.lua" }
      local text = example[2]
      local notices = {}
      local source, store = make_sut(function()
        return text, "is a directory"
      end, function(path)
        notices[#notices + 1] = path
      end)
      if text then
        assert(store.trust(project.path, text))
      end

      source.get(project, "/repo/README.md")
      local quiet = #notices
      source.get(project, "/repo/a.yml")
      source.get(project, "/repo/b.yml")

      t.eq({ 0, { project.path } }, { quiet, notices })
    end)
  end

  t.it("keeps one project's modifications to the types argument out of other projects", function()
    local first = { path = "/first/.yamlect.lua" }
    local second = { path = "/second/.yamlect.lua" }
    local texts = {
      [first.path] = 'local is = ...; pcall(rawset, is, "kubernetes", is.gitlab); return {}',
      [second.path] = "local is = ...; return {{ type = is.kubernetes }}",
    }
    local source, store = make_sut(function(path)
      return texts[path]
    end)
    assert(store.trust(first.path, texts[first.path]))
    assert(store.trust(second.path, texts[second.path]))

    source.get(first, "deploy.yml")
    local compiled = source.get(second, "deploy.yml")

    t.eq("kubernetes", rules.match(compiled, { path = "deploy.yml" }))
  end)
end)
