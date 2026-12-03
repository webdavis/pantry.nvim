local t = require("test.testutil")
local blocks = require("pantry.blocks")
local scopes = require("pantry.blocks.scopes")

local SAMPLES = "tests/unit/blocks/samples/"

local parse_sample = function(language, file)
  local lines = vim.fn.readfile(SAMPLES .. file)
  local source = table.concat(lines, "\n")
  local root, kind_of = blocks.parse(source, language)
  return root, kind_of, lines, source
end

local chain_at = function(language, file, line)
  local root, kind_of, lines = parse_sample(language, file)
  local row = line - 1
  local column = #lines[line] - 1
  local node = root:named_descendant_for_range(row, column, row, column)
  local chain = {}
  for _, scope in ipairs(scopes.chain(node, kind_of, nil, nil, row, column)) do
    chain[#chain + 1] = ("%d %s"):format(scope.line, scope.kind)
  end
  return chain
end

local blocks_in = function(language, file)
  local found = {}
  local root = parse_sample(language, file)
  local function visit(node)
    local first, _, last = node:range()
    if last > first then
      found[node:type()] = true
    end
    for child in node:iter_children() do
      visit(child)
    end
  end
  visit(root)
  return found
end

local entries_missing_from_sample = function(language, file)
  local found = blocks_in(language, file)
  local missing = {}
  for node_type in pairs(require("pantry.blocks.languages." .. language)) do
    if not found[node_type] then
      missing[#missing + 1] = node_type
    end
  end
  table.sort(missing)
  return missing
end

local LANGUAGES = {
  {
    name = "bash",
    file = "sample.sh",
    line = 9,
    chain = { "1 function", "2 loop", "3 loop", "4 condition", "6 condition", "7 condition", "8 condition" },
  },
  { name = "elixir", file = "sample.ex", line = 3, chain = { "1 class", "2 function" }, inventory = false },
  { name = "go", file = "sample.go", line = 5, chain = { "3 function", "4 condition" }, inventory = false },
  {
    name = "javascript",
    file = "sample.js",
    line = 4,
    chain = { "1 class", "2 function", "3 condition" },
    inventory = false,
  },
  {
    name = "json",
    file = "sample.json",
    line = 5,
    chain = { "1 data", "2 key", "2 data", "3 data", "4 key", "4 data", "5 key" },
  },
  {
    name = "lua",
    file = "sample.lua",
    line = 9,
    chain = { "1 data", "2 function", "3 loop", "4 loop", "5 loop", "6 condition", "8 condition" },
  },
  { name = "markdown", file = "sample.md", line = 9, chain = { "1 section", "5 section", "7 data", "8 data" } },
  {
    name = "python",
    file = "sample.py",
    line = 8,
    chain = { "1 class", "2 function", "3 loop", "4 loop", "5 condition", "7 condition" },
  },
  {
    name = "ruby",
    file = "sample.rb",
    line = 4,
    chain = { "1 class", "2 function", "3 condition" },
    inventory = false,
  },
  {
    name = "rust",
    file = "sample.rs",
    line = 9,
    chain = { "1 class", "2 function", "3 loop", "4 loop", "5 loop", "6 condition", "7 condition", "8 condition" },
  },
  {
    name = "swift",
    file = "sample.swift",
    line = 8,
    chain = { "1 class", "2 function", "3 loop", "4 loop", "5 condition", "6 condition", "7 condition" },
  },
  { name = "toml", file = "sample.toml", line = 7, chain = { "4 key", "5 key" } },
  { name = "tsx", file = "sample.tsx", line = 3, chain = { "1 function", "2 condition" }, inventory = false },
  {
    name = "typescript",
    file = "sample.ts",
    line = 4,
    chain = { "1 class", "2 function", "3 condition" },
    inventory = false,
  },
  { name = "yaml", file = "sample.yaml", line = 6, chain = { "1 key", "2 data", "3 key", "5 key", "6 data" } },
  { name = "zig", file = "sample.zig", line = 3, chain = { "1 function", "2 condition" }, inventory = false },
}

t.describe("blocks languages", function()
  for _, language in ipairs(LANGUAGES) do
    t.it(("lists the enclosing blocks of the %s sample"):format(language.name), function()
      t.eq(language.chain, chain_at(language.name, language.file, language.line))
    end)

    if language.inventory ~= false then
      t.it(("holds a block in the %s sample for every entry of its list"):format(language.name), function()
        t.eq({}, entries_missing_from_sample(language.name, language.file))
      end)
    end
  end
end)

t.describe("blocks language constructs", function()
  t.it("keeps the anonymous function and nested data inside a try block", function()
    t.eq(
      { "7 class", "21 function", "22 block", "23 function", "24 data", "25 data", "26 data" },
      chain_at("elixir", "sample.ex", 27)
    )
  end)

  t.it("keeps each switch and select branch as a Go block", function()
    t.eq({ "19 function", "25 loop", "26 condition", "27 condition" }, chain_at("go", "sample.go", 28))
    t.eq({ "19 function", "25 loop", "30 condition", "31 condition" }, chain_at("go", "sample.go", 32))
    t.eq({ "19 function", "25 loop", "34 condition", "35 condition" }, chain_at("go", "sample.go", 36))
    t.eq({ "19 function", "25 loop", "34 condition", "37 condition" }, chain_at("go", "sample.go", 38))
  end)

  t.it("keeps JavaScript branches separate from their enclosing statements", function()
    t.eq(
      { "29 function", "33 loop", "34 block", "35 condition", "36 condition" },
      chain_at("javascript", "sample.js", 37)
    )
    t.eq(
      { "29 function", "33 loop", "34 block", "35 condition", "38 condition", "39 condition", "41 condition" },
      chain_at("javascript", "sample.js", 42)
    )
    t.eq({ "29 function", "33 loop", "34 block", "45 block" }, chain_at("javascript", "sample.js", 46))
    t.eq({ "29 function", "33 loop", "34 block", "47 block" }, chain_at("javascript", "sample.js", 48))
  end)

  t.it("keeps the rescue and ensure branches inside a Ruby lambda", function()
    t.eq(
      { "37 class", "38 function", "39 function", "40 block", "42 block" },
      chain_at("ruby", "sample.rb", 43)
    )
    t.eq(
      { "37 class", "38 function", "39 function", "40 block", "46 block" },
      chain_at("ruby", "sample.rb", 47)
    )
  end)

  t.it("keeps nested TSX elements inside a component", function()
    t.eq({ "87 function", "88 block", "89 block" }, chain_at("tsx", "sample.tsx", 90))
  end)

  t.it("keeps TypeScript type declarations inside their namespace", function()
    t.eq({ "80 class", "81 data" }, chain_at("typescript", "sample.ts", 82))
    t.eq({ "80 class", "86 data" }, chain_at("typescript", "sample.ts", 87))
  end)

  t.it("keeps Zig switch cases and their nested else branches", function()
    t.eq(
      { "16 function", "31 loop", "33 condition", "33 condition", "34 condition", "35 condition", "37 condition" },
      chain_at("zig", "sample.zig", 38)
    )
  end)
end)

t.describe("blocks names", function()
  local names_at = function(language, file, line)
    local root, kind_of, lines, source = parse_sample(language, file)
    local row = line - 1
    local column = #lines[line] - 1
    local node = root:named_descendant_for_range(row, column, row, column)
    local names = {}
    for _, scope in ipairs(scopes.chain(node, kind_of, source)) do
      names[#names + 1] = scope.index and ("[%d]"):format(scope.index) or scope.name or "-"
    end
    return names
  end

  t.it("names the keys of JSON and numbers the items of its lists", function()
    t.eq({ "-", '"servers"', "-", "[0]", '"tls"', "-", '"on"' }, names_at("json", "sample.json", 5))
  end)

  t.it("names the keys of YAML and numbers the items of its lists", function()
    t.eq({ "servers", "[0]", "tls", "list", "[0]" }, names_at("yaml", "sample.yaml", 6))
  end)

  t.it("names the tables and keys of TOML", function()
    t.eq({ "hosts", "ports" }, names_at("toml", "sample.toml", 7))
  end)

  t.it("names classes and functions, and leaves other blocks unnamed", function()
    t.eq({ "A", "run", "-", "-", "-", "-" }, names_at("python", "sample.py", 8))
  end)
end)
