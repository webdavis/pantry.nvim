local t = require("test.testutil")
local blocks = require("pantry.blocks")
local scopes = require("pantry.blocks.scopes")

local SAMPLES = "tests/unit/blocks/samples/"

local parse_sample = function(language, file)
  local input = assert(io.open(SAMPLES .. file, "rb"))
  local source = input:read("*a")
  input:close()
  local lines = vim.split(source, "\n", { plain = true })
  if source:sub(-1) == "\n" then
    lines[#lines] = nil
  end
  local root, kind_of = blocks.parse(source, language)
  return root, kind_of, lines, source
end

local chain_at = function(root, kind_of, row, text)
  local column = math.max(#text - 1, 0)
  local node = root:named_descendant_for_range(row, column, row, column)
  local chain = {}
  for _, scope in ipairs(scopes.chain(node, kind_of, nil, nil, row, column)) do
    chain[#chain + 1] = ("%d %s"):format(scope.line, scope.kind)
  end
  return chain
end

local blocks_in = function(language, file)
  local found = {}
  local root, kind_of = parse_sample(language, file)
  local function visit(node)
    local first, _, last, column = node:range()
    if node:named() and (column == 0 and last - 1 or last) > first and kind_of(node) then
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
  { name = "bash", file = "sample.sh" },
  { name = "c", file = "sample.c" },
  { name = "c_sharp", file = "sample.cs" },
  { name = "clojure", file = "sample.cljc" },
  { name = "cmake", file = "sample.cmake" },
  { name = "cpp", file = "sample.cpp" },
  { name = "css", file = "sample.css" },
  { name = "dart", file = "sample.dart" },
  { name = "diff", file = "sample.diff" },
  { name = "dtd", file = "sample.dtd" },
  { name = "elixir", file = "sample.ex" },
  { name = "fish", file = "sample.fish" },
  { name = "git_config", file = "sample.gitconfig" },
  { name = "go", file = "sample.go" },
  { name = "graphql", file = "sample.graphql" },
  { name = "haskell", file = "sample.hs" },
  { name = "hcl", file = "sample.hcl" },
  { name = "heex", file = "sample.heex" },
  { name = "html", file = "sample.html" },
  { name = "http", file = "sample.http" },
  { name = "ini", file = "sample.ini" },
  { name = "java", file = "sample.java" },
  { name = "javascript", file = "sample.js" },
  { name = "json", file = "sample.json" },
  { name = "just", file = "sample.just" },
  { name = "kotlin", file = "sample.kt" },
  { name = "latex", file = "sample.tex" },
  { name = "lua", file = "sample.lua" },
  { name = "make", file = "sample.mk" },
  { name = "markdown", file = "sample.md" },
  { name = "ninja", file = "sample.ninja" },
  { name = "nix", file = "sample.nix" },
  { name = "nu", file = "sample.nu" },
  { name = "perl", file = "sample.pl" },
  { name = "php", file = "sample.php" },
  { name = "powershell", file = "sample.ps1" },
  { name = "proto", file = "sample.proto" },
  { name = "python", file = "sample.py" },
  { name = "query", file = "sample.scm" },
  { name = "r", file = "sample.R" },
  { name = "ron", file = "sample.ron" },
  { name = "ruby", file = "sample.rb" },
  { name = "rust", file = "sample.rs" },
  { name = "scala", file = "sample.scala" },
  { name = "scss", file = "sample.scss" },
  { name = "sql", file = "sample.sql" },
  { name = "svelte", file = "sample.svelte" },
  { name = "swift", file = "sample.swift" },
  { name = "terraform", file = "sample.tf" },
  { name = "toml", file = "sample.toml" },
  { name = "tsx", file = "sample.tsx" },
  { name = "typescript", file = "sample.ts" },
  { name = "typst", file = "sample.typ" },
  { name = "vim", file = "sample.vim" },
  { name = "vue", file = "sample.vue" },
  { name = "xml", file = "sample.xml" },
  { name = "yaml", file = "sample.yaml" },
  { name = "zig", file = "sample.zig" },
  { name = "zsh", file = "sample.zsh" },
}

t.describe("blocks languages", function()
  for _, language in ipairs(LANGUAGES) do
    t.it(("lists the enclosing blocks on every row of the %s sample"):format(language.name), function()
      local expected = vim.fn.readfile(SAMPLES .. language.file .. ".chains")
      local root, kind_of, lines = parse_sample(language.name, language.file)

      t.eq(false, root:has_error(), language.file .. " has a parse error")
      t.eq(#lines, #expected, language.file .. " needs one chain per row")
      for number, text in ipairs(lines) do
        local chain = chain_at(root, kind_of, number - 1, text)
        local actual = number .. ":" .. (#chain > 0 and " " .. table.concat(chain, " > ") or "")

        t.eq(expected[number], actual, ("%s:%d: %s"):format(language.file, number, text))
      end
    end)

    t.it(("holds a block in the %s sample for every entry of its list"):format(language.name), function()
      local missing = entries_missing_from_sample(language.name, language.file)

      t.eq({}, missing)
    end)
  end

  t.it("only keeps SCSS includes with content inside conditional rules", function()
    local source = table.concat(vim.fn.readfile(SAMPLES .. "sample.scss"), "\n")
    local root, kind_of = require("pantry.blocks").parse(source, "scss")

    local without_body = root:named_descendant_for_range(26, 8, 26, 8)
    local with_body = root:named_descendant_for_range(28, 10, 28, 10)
    local kinds_without = vim.tbl_map(function(scope)
      return scope.kind
    end, scopes.chain(without_body, kind_of))
    local kinds_with = vim.tbl_map(function(scope)
      return scope.kind
    end, scopes.chain(with_body, kind_of))

    t.eq({ "class", "condition", "condition", "class" }, kinds_without)
    t.eq({ "class", "condition", "condition", "class", "block" }, kinds_with)
  end)

  t.it("keeps explicit Typst content inside named functions without adding section wrappers", function()
    local source = table.concat(vim.fn.readfile(SAMPLES .. "sample.typ"), "\n")
    local root, kind_of = require("pantry.blocks").parse(source, "typst")

    local node = root:named_descendant_for_range(34, 10, 34, 10)
    local kinds = vim.tbl_map(function(scope)
      return scope.kind
    end, scopes.chain(node, kind_of))

    t.eq({ "section", "section", "section", "function", "data" }, kinds)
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
    local names = names_at("json", "sample.json", 5)

    t.eq({ "-", '"servers"', "-", "[0]", '"tls"', "-", '"on"' }, names)
  end)

  t.it("names the keys of YAML and numbers the items of its lists", function()
    local names = names_at("yaml", "sample.yaml", 6)

    t.eq({ "servers", "[0]", "tls", "list", "[0]" }, names)
  end)

  t.it("names LaTeX environments and sections by their titles", function()
    local names = names_at("latex", "sample.tex", 10)

    t.eq({
      "document",
      "Field Guide",
      "Measurements",
      "Distances",
      "Triangles",
      "Right triangles",
      "Theorem",
      "Formula",
    }, names)
  end)

  t.it("names Typst sections by their headings", function()
    local names = names_at("typst", "sample.typ", 5)

    t.eq({ "Field Guide", "Catalog", "Entries" }, names)
  end)

  t.it("names the tables and keys of TOML", function()
    local names = names_at("toml", "sample.toml", 7)

    t.eq({ "hosts", "ports" }, names)
  end)

  t.it("names classes and functions, and leaves other blocks unnamed", function()
    local names = names_at("python", "sample.py", 8)

    t.eq({ "A", "run", "-", "-", "-", "-" }, names)
  end)

  t.it("names R functions by the name they are assigned to", function()
    local arrows = names_at("r", "sample.R", 8)
    local unspaced = names_at("r", "sample.R", 25)
    local equals = names_at("r", "sample.R", 28)
    local rightwards = names_at("r", "sample.R", 31)

    t.eq({ "greet", "greet_name", "-", "-", "-", "-" }, arrows)
    t.eq({ "shout" }, unspaced)
    t.eq({ "whisper" }, equals)
    t.eq({ "echo" }, rightwards)
  end)

  t.it("leaves R functions that are not assigned unnamed rather than using the function keyword", function()
    local callback = names_at("r", "sample.R", 21)

    t.eq({ "greet", "-" }, callback)
  end)
end)
