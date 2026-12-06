local t = require("test.testutil")
local changed = require("pantry.yamlect.schema_associations").changed
local uri = "file:///work/deploy.yaml"

t.describe("yamlect schema associations", function()
  t.it("adds a schema binding for a file", function()
    local map = changed(nil, { [uri] = "kubernetes" })

    t.eq({ kubernetes = { uri } }, map)
  end)

  t.it("replaces one schema with another for the same file", function()
    local openapi = "https://example.com/openapi.schema.json"

    local map = changed({ [uri] = "kubernetes" }, { [uri] = openapi })

    t.eq({ [openapi] = { uri } }, map)
  end)

  t.it("sends an empty map to remove the last binding", function()
    local map = changed({ [uri] = "kubernetes" }, {})

    t.eq({}, map)
  end)

  t.it("escapes glob characters in the file URI", function()
    local map = changed(nil, { ["file:///work/pod(*+).yaml"] = "kubernetes" })

    t.eq({ kubernetes = { [[file:///work/pod\(\*\+\).yaml]] } }, map)
  end)

  t.it("skips sending a map with no bindings on first attach", function()
    local map = changed(nil, {})

    t.eq(nil, map)
  end)

  t.it("skips resending identical bindings", function()
    local map = changed({ [uri] = "kubernetes" }, { [uri] = "kubernetes" })

    t.eq(nil, map)
  end)

  t.it("groups two files with the same schema", function()
    local other = "file:///work/service.yaml"

    local map = assert(changed(nil, { [uri] = "kubernetes", [other] = "kubernetes" }))

    table.sort(map.kubernetes)
    t.eq({ kubernetes = { uri, other } }, map)
  end)
end)
