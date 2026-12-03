local t = require("test.testutil")
local lines = require("tests.helpers.sticky_layers")("core.lines")

local scope = function(line, text)
  return { line = line, kind = "data", text = text }
end

local lines_of = function(chain)
  local numbers = {}
  for index, kept in ipairs(chain) do
    numbers[index] = kept.line
  end
  return numbers
end

t.describe("sticky-context lines", function()
  t.it("leaves out a scope whose line holds only brackets", function()
    local chain = { scope(1, "{"), scope(2, '  "servers": ['), scope(3, "    {"), scope(4, "      [ {") }

    t.eq({ 2 }, lines_of(lines.worth_pinning(chain, 5)))
  end)

  t.it("keeps a scope whose line names something", function()
    local chain = { scope(1, "local M = {"), scope(2, "  - name: a"), scope(3, "# Title") }

    t.eq({ 1, 2, 3 }, lines_of(lines.worth_pinning(chain, 4)))
  end)

  t.it("uses the kind pins rank highest when several scopes open on one row", function()
    local text = "template <typename T> T run(T x) {"
    local wrapper = { line = 1, kind = "class", text = text }
    local header = { line = 1, kind = "function", text = text }
    local body = { line = 1, kind = "block", text = text }

    local kept = lines.worth_pinning({ wrapper, header, body }, 2)

    t.eq({ header }, kept)
  end)
end)
