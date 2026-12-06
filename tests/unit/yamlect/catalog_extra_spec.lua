local t = require("test.testutil")
local catalog = require("pantry.yamlect.catalog")
local eq = t.eq

local make_sut = catalog.new

t.describe("yamlect catalog extensions", function()
  t.it("adds a custom type to text and Lua lookups with a YAML filetype by default", function()
    local sut = assert(make_sut({ ["acme.env.bundle"] = {} }))

    local name = sut:find("acme.env.bundle")
    local value = sut.types.acme.env.bundle

    eq("acme.env.bundle", name)
    eq(name, sut:name(value))
    eq("yaml", sut:filetype(name))
  end)

  t.it("overrides a built-in filetype only for its own catalog", function()
    local custom = assert(make_sut({ ["helm.template"] = { filetype = "yaml.custom" } }))
    local defaults = assert(make_sut())

    local custom_filetype = custom:filetype("helm.template")
    local default_filetype = defaults:filetype("helm.template")

    eq("yaml.custom", custom_filetype)
    eq("helm", default_filetype)
  end)

  t.it("reserves the plain YAML type", function()
    local sut, message = make_sut({ yaml = { filetype = "yaml.custom" } })

    eq(nil, sut)
    eq('["yaml"]: yaml is reserved', message)
  end)

  t.it("rejects extensions that turn a type into a namespace or the reverse", function()
    local examples = {
      { ["helm.chart.extra"] = {} },
      { helm = {} },
      { acme = {}, ["acme.bundle"] = {} },
    }

    for _, extra in ipairs(examples) do
      local sut, message = make_sut(extra)

      eq(nil, sut)
      eq(true, message:find("already names", 1, true) ~= nil)
    end
  end)

  t.it("locates invalid types options without knowing the setup path", function()
    local examples = {
      { false, ": expected a map" },
      { { {} }, "[1]: expected a dotted type name" },
      { { ["acme..bundle"] = {} }, '["acme..bundle"]: invalid type segment' },
      { { ["acme.bundle"] = false }, '["acme.bundle"]: expected a table' },
      { { ["acme.bundle"] = { ft = "yaml" } }, '["acme.bundle"].ft: expected only filetype or schema' },
      { { ["acme.bundle"] = { filetype = false } }, '["acme.bundle"].filetype:' },
      { { ["acme.bundle"] = { filetype = "" } }, '["acme.bundle"].filetype:' },
      { { ["acme.bundle"] = { filetype = "yaml/custom" } }, '["acme.bundle"].filetype:' },
    }

    for _, example in ipairs(examples) do
      local sut, message = make_sut(example[1])

      eq(nil, sut)
      eq(example[2], message:sub(1, #example[2]))
    end
  end)
end)
