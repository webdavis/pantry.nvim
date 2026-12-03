local t = require("test.testutil")
local grammars = require("tests.helpers.grammars")
local scopes = require("pantry.blocks.scopes")

local SAMPLES = "tests/unit/blocks/samples/"

local root_of = function(language, file)
  local source = table.concat(vim.fn.readfile(SAMPLES .. file), "\n")
  return vim.treesitter.get_string_parser(source, language):parse()[1]:root()
end

local chain_at = function(language, file, line)
  local root = root_of(language, file)
  local row = line - 1
  local column = #vim.fn.readfile(SAMPLES .. file)[line] - 1
  local node = root:named_descendant_for_range(row, column, row, column)
  local chain = {}
  local list = require("pantry.blocks.languages." .. language)
  local kind_of = function(found)
    return list[found:type()]
  end
  for _, scope in ipairs(scopes.chain(node, kind_of)) do
    chain[#chain + 1] = ("%d %s"):format(scope.line, scope.kind)
  end
  return chain
end

local blocks_in = function(language, file)
  local found = {}
  local function visit(node)
    local first, _, last = node:range()
    if last > first then
      found[node:type()] = true
    end
    for child in node:iter_children() do
      visit(child)
    end
  end
  visit(root_of(language, file))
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
    name = "lua",
    file = "sample.lua",
    line = 9,
    chain = { "1 data", "2 function", "3 loop", "4 loop", "5 loop", "6 condition", "8 condition" },
  },
  {
    name = "json",
    file = "sample.json",
    line = 5,
    chain = { "1 data", "2 key", "2 data", "3 data", "4 key", "4 data", "5 key" },
  },
  { name = "yaml", file = "sample.yaml", line = 6, chain = { "1 key", "2 data", "3 key", "5 key", "6 data" } },
  { name = "toml", file = "sample.toml", line = 7, chain = { "4 key", "5 key" } },
  { name = "markdown", file = "sample.md", line = 9, chain = { "1 section", "5 section", "7 data", "8 data" } },
  {
    name = "python",
    file = "sample.py",
    line = 8,
    chain = { "1 class", "2 function", "3 loop", "4 loop", "5 condition", "7 condition" },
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
  {
    name = "bash",
    file = "sample.sh",
    line = 9,
    chain = { "1 function", "2 loop", "3 loop", "4 condition", "6 condition", "7 condition", "8 condition" },
  },
}

t.describe("blocks languages", function()
  grammars.use()

  for _, language in ipairs(LANGUAGES) do
    t.it(("lists the enclosing blocks of the %s sample"):format(language.name), function()
      t.eq(language.chain, chain_at(language.name, language.file, language.line))
    end)

    t.it(("holds a block in the %s sample for every entry of its list"):format(language.name), function()
      t.eq({}, entries_missing_from_sample(language.name, language.file))
    end)
  end
end)

t.describe("blocks names", function()
  grammars.use()

  local names_at = function(language, file, line)
    local source = table.concat(vim.fn.readfile(SAMPLES .. file), "\n")
    local root = vim.treesitter.get_string_parser(source, language):parse()[1]:root()
    local row = line - 1
    local column = #vim.fn.readfile(SAMPLES .. file)[line] - 1
    local node = root:named_descendant_for_range(row, column, row, column)
    local list = require("pantry.blocks.languages." .. language)
    local kind_of = function(found)
      return list[found:type()]
    end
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
