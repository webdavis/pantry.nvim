local t = require("test.testutil")
local scopes = require("pantry.blocks.scopes")
local Source = require("pantry.sticky-context.read.source")
local facts = require("pantry.sticky-context.core.facts")
local wording = require("pantry.sticky-context.present.wording")

local LIMITS = { nesting = 5, complexity = 12, exits = 6, arguments = 5 }

local MARKDOWN = { "# Plan", "", "- [x] Ship", "", "```", "make", "test", "```" }

local make_sut = function(lines, language, kinds)
  local source = table.concat(lines, "\n")
  local root = vim.treesitter.get_string_parser(source, language):parse()[1]:root()
  kinds = kinds or require("pantry.blocks.languages." .. language)
  local kind_of = function(node)
    return kinds[node:type()]
  end
  local read = Source.new({
    tree = function()
      return root, kind_of, language
    end,
    text_of = function(node)
      return vim.treesitter.get_node_text(node, source)
    end,
    diagnostics = function()
      return {}
    end,
  })
  return function(subject, cursor)
    local row, column = cursor[1] - 1, cursor[2]
    local node = root:named_descendant_for_range(row, column, row, column)
    local _, path = scopes.chain(node, kind_of, source, language == "json" or language == "yaml")
    return read(source, subject, cursor, path)
  end
end

t.describe("sticky-context fact sources", function()
  t.it("reads the Markdown section even when the facts ride on a fenced block", function()
    local read = make_sut(MARKDOWN, "markdown")
    local pinned = { line = 5, last = 8, kind = "data" }

    local found = read(pinned, { 7, 1 })

    t.eq({ done = 1, total = 1 }, found.tasks)
  end)

  t.it("does not count words in a non-Markdown section", function()
    local read = make_sut({ "return {", '  title = "Field Guide",', "}" }, "lua", { table_constructor = "section" })
    local pinned = { line = 1, last = 3, kind = "section" }

    local found = read(pinned, { 2, 9 })

    t.eq(nil, found.words)
  end)

  t.it("counts ordered tasks in subsections but ignores task examples in fences", function()
    local read = make_sut({
      "# Plan",
      "",
      "1. [x] Ship",
      "",
      "## Checks",
      "",
      "1. [X] Build",
      "2. [ ] Test",
      "",
      "```",
      "- [x] Example",
      "```",
    }, "markdown")

    local found = read({ line = 1, kind = "section" }, { 3, 0 })

    t.eq({ done = 2, total = 3 }, found.tasks)
  end)

  t.it("counts the if but not its unconditional else as a decision", function()
    local read = make_sut({
      "local function choose(ready)",
      "  if ready then",
      "    return 1",
      "  else",
      "    return 2",
      "  end",
      "end",
    }, "lua")

    local found = read({ line = 1, last = 7, kind = "function" }, { 5, 6 })

    t.eq(1, found.branches)
  end)

  t.it("shows only the first line of the doc comment immediately above a Lua function", function()
    local read = make_sut({
      "--- Set the label.",
      "--- A second line.",
      "local run = function()",
      "  return true",
      "end",
    }, "lua")

    local shown = facts.choose(read({ line = 3, last = 5, kind = "function" }, { 4, 4 }), LIMITS)

    t.eq("Set the label.", wording.of(shown[1]))
  end)

  t.it("names the Bash positional arguments assigned in the pinned function", function()
    local read = make_sut({
      "run() {",
      '  local label="$1"',
      '  local -a rest=("$@")',
      "  # $2 is only in a comment",
      "  printf '%s\\n' '$3 is only in a literal'",
      '  inner() { echo "$4"; }',
      "}",
    }, "bash")

    local shown = facts.choose(read({ line = 1, last = 7, kind = "function" }, { 3, 3 }), LIMITS)

    t.eq("$1 label · $@ rest", wording.of(shown[1]))
  end)

  t.it("shows an explicit Rust return type below the pinned line", function()
    local read = make_sut({ "fn ready(", "    flag: bool,", ") -> bool {", "    flag", "}" }, "rust")

    local shown = facts.choose(read({ line = 1, last = 5, kind = "function" }, { 4, 5 }), LIMITS)

    t.eq("returns bool", wording.of(shown[1]))
  end)

  t.it("does not repeat the return type written on the pinned line", function()
    local read = make_sut({ "fn ready() -> bool {", "    true", "}" }, "rust")

    local found = read({ line = 1, last = 3, kind = "function" }, { 2, 5 })

    t.eq(nil, found.return_type)
  end)

  t.it("shows the Swift result type without its constraints", function()
    local read = make_sut({
      "func ready<T>(",
      "    item: T",
      ") async throws -> [Bool]?",
      "where T: Equatable {",
      "    nil",
      "}",
    }, "swift")

    local shown = facts.choose(read({ line = 1, last = 6, kind = "function" }, { 5, 5 }), LIMITS)

    t.eq("returns [Bool]?", wording.of(shown[1]))
  end)

  t.it("shows a jq path to the cursor in YAML, even when the last key is not pinned", function()
    local read = make_sut({ "servers:", "  - name: a", "  - tls: true" }, "yaml")
    local pinned = { line = 1, last = 3, kind = "key", name = "servers" }

    local chosen = facts.choose(read(pinned, { 3, 5 }), LIMITS)

    t.eq(".servers[1].tls", wording.of(chosen[#chosen]))
  end)

  t.it("includes a scalar's index in the JSON path", function()
    local read = make_sut({ "{", '  "ports": [', "    80,", "    443", "  ]", "}" }, "json")
    local pinned = { line = 2, last = 5, kind = "key", name = '"ports"' }

    local chosen = facts.choose(read(pinned, { 4, 4 }), LIMITS)

    t.eq(".ports[1]", wording.of(chosen[#chosen]))
  end)
end)
