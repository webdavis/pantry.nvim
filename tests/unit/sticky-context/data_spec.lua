local t = require("test.testutil")
local data = require("pantry.sticky-context.read.data")

local JSON = {
  "{",
  '  "servers": [',
  '    { "name": "a" },',
  '    { "name": "b", "port": 80, "tls": true },',
  '    { "name": "c" }',
  "  ]",
  "}",
}

local facts_at = function(lines, language, row, column)
  local source = table.concat(lines, "\n")
  local root = vim.treesitter.get_string_parser(source, language):parse()[1]:root()
  return data.of(root:named_descendant_for_range(row, column, row, column))
end

t.describe("sticky-context data facts", function()
  t.it("gives the place of the list item around the cursor", function()
    local found = facts_at(JSON, "json", 3, 20)

    t.eq({ index = 2, count = 3 }, found.item)
  end)

  t.it("counts the keys of the object around the cursor", function()
    local found = facts_at(JSON, "json", 3, 20)

    t.eq(3, found.keys)
  end)

  t.it("reads the lists and mappings of YAML", function()
    local yaml = { "servers:", "  - name: a", "  - name: b", "    port: 80" }

    local found = facts_at(yaml, "yaml", 3, 6)

    t.eq({ item = { index = 2, count = 2 }, keys = 2 }, found)
  end)
end)
