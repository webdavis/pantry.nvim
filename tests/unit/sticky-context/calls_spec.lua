local t = require("test.testutil")
local blocks = require("pantry.blocks")
local calls = require("pantry.sticky-context.read.calls")

local text_of = function(node, source)
  return vim.treesitter.get_node_text(node, source)
end

local document = function(lines, tick)
  local source = table.concat(lines, "\n")
  local root, kind_of = blocks.parse(source, "lua")
  local visits = 0
  local doc = {
    buf = 1,
    tick = tick,
    source = source,
    root = root,
    language = "lua",
    kind_of = function(node)
      visits = visits + 1
      return kind_of(node)
    end,
  }
  return doc, function()
    return visits
  end
end

local function_at = function(doc, row)
  local fn = doc.root:named_descendant_for_range(row, 6, row, 6)
  while doc.kind_of(fn) ~= "function" do
    fn = fn:parent()
  end
  return fn
end

local LINES = { "local function helper() end", "local function main()", "  helper()", "end" }
for index = 1, 40 do
  LINES[#LINES + 1] = ("local function other_%d() return %d end"):format(index, index)
end

t.describe("sticky-context calls", function()
  t.it("collects the file's function names once per edit", function()
    local doc, visits = document(LINES, 7)
    local fn = function_at(doc, 1)
    calls.declared_callees(doc, fn, text_of)
    local first = visits()

    local again = calls.declared_callees(doc, fn, text_of)
    local second = visits() - first

    t.eq({ "helper" }, again)
    t.eq(true, second < first / 2, ("%d visits after %d"):format(second, first))
  end)

  t.it("collects the names again after an edit", function()
    local doc = document(LINES, 8)
    calls.declared_callees(doc, function_at(doc, 1), text_of)
    local edited = { "local function helper() end", "local function main()", "  helper()", "  added()", "end" }
    edited[#edited + 1] = "local function added() end"
    local changed = document(edited, 9)

    local found = calls.declared_callees(changed, function_at(changed, 1), text_of)

    t.eq({ "helper", "added" }, found)
  end)
end)
