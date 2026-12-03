local t = require("test.testutil")
local fake = require("tests.helpers.sticky_lsp")
local leaks = require("tests.helpers.leaks")
local facts = require("pantry.sticky-context.core.facts")
local wording = require("pantry.sticky-context.present.wording")

local LIMITS = { nesting = 5, complexity = 12, exits = 6, arguments = 5 }
local CURRENT = "/project/main.lua"
local TARGET = { "local function parse()", "  return 1", "end" }

local make_sut

t.describe("sticky-context language server facts", function()
  leaks.fail_on_survivors()

  t.it("groups call sites by their enclosing function and counts other references", function()
    local read = make_sut(TARGET, {
      ["textDocument/references"] = {
        { uri = "file:///project/main.lua", range = { start = { line = 4, character = 2 } } },
        { uri = "file:///project/main.lua", range = { start = { line = 5, character = 2 } } },
        { uri = "file:///project/main.lua", range = { start = { line = 7, character = 9 } } },
        { uri = "file:///project/other.lua", range = { start = { line = 1, character = 6 } } },
      },
    }, {
      [CURRENT] = {
        "local function parse()",
        "  return 1",
        "end",
        "local function first()",
        "  parse()",
        "  parse()",
        "end",
        "local f = parse",
      },
      ["/project/other.lua"] = { "local function second()", "  mod.parse()", "end" },
    })

    local shown = read()

    t.eq({ "2 callers in 2 files", "4 references" }, shown)
  end)

  t.it("names distinct project calls in body order without counting a nested function's calls", function()
    local read = make_sut({
      "local function run()",
      "  local function later() ignored() end",
      "  parse(); render()",
      "  parse(); print(); save()",
      "end",
    }, {
      ["textDocument/definition"] = function(params)
        local row, col = params.position.line, params.position.character
        local file = row == 1 and "ignored.lua"
          or row == 2 and (col == 2 and "parse.lua" or "render.lua")
          or row == 3 and (col == 2 and "parse.lua" or col == 20 and "save.lua")
        return {
          uri = file and "file:///project/" .. file or "file:///runtime/print.lua",
          range = { start = { line = 0, character = 0 } },
        }
      end,
    })

    local shown = read()

    t.eq({ "calls parse, render +1" }, shown)
  end)
end)

make_sut = function(lines, answers, files)
  local client = fake.client(answers)
  local kinds = require("pantry.blocks.languages.lua")
  local document = function(path, contents)
    local source = table.concat(contents, "\n")
    local tree = vim.treesitter.get_string_parser(source, "lua"):parse()[1]
    return {
      file = path,
      source = source,
      root = tree:root(),
      language = "lua",
      kind_of = function(node)
        return kinds[node:type()]
      end,
      line = function(row)
        return contents[row + 1] or ""
      end,
    }
  end
  local doc = document(CURRENT, files and files[CURRENT] or lines)
  local reader = leaks.track(
    require("pantry.sticky-context.read.lsp").new({
      clients = function()
        return { client }
      end,
      text_of = vim.treesitter.get_node_text,
      uri_of = vim.uri_from_fname,
      path_of = vim.uri_to_fname,
      document = function(path, reply)
        reply(files and files[path] and document(path, files[path]))
      end,
      byte_index = vim.str_byteindex,
      utf_index = vim.str_utfindex,
    }),
    "sticky LSP reader"
  )
  return function()
    local shown
    reader(doc, doc.root:named_child(0), function(values)
      shown = {}
      for index, fact in ipairs(facts.choose(values, LIMITS)) do
        shown[index] = wording.of(fact)
      end
    end)
    return shown
  end
end
