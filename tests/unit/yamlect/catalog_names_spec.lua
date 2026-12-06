local t = require("test.testutil")
local catalog = require("pantry.yamlect.catalog")

t.describe("yamlect catalog names", function()
  t.it("lists built-in and custom types without listing their namespaces", function()
    local types = assert(catalog.new({ ["acme.extra"] = {}, ["acme.bundle"] = {} }))

    local names = types:names()

    t.eq(
      { "acme.bundle", "acme.extra", "yaml" },
      vim.tbl_filter(function(name)
        return vim.startswith(name, "acme") or name == "yaml"
      end, names)
    )
  end)
end)
