local t = require("test.testutil")
local operator = require("pantry.clipboard.operator")
local eq = t.eq

local notices = function(event, failure)
  local seen = {}
  operator.announce(event, function(message, level)
    table.insert(seen, { message = message, level = level })
  end, 80, failure)
  return seen
end

t.describe("clipboard operator", function()
  t.it("a yank into the clipboard says how much it copied", function()
    local seen = notices({ operator = "y", regname = "+", regcontents = { "first", "second" }, regtype = "V" })

    eq({ { message = "Copied 2 lines", level = vim.log.levels.INFO } }, seen)
  end)

  t.it("a yank the clipboard refuses warns with the reason in place of Copied", function()
    local event = { operator = "y", regname = "+", regcontents = { "first" }, regtype = "v" }

    local seen = notices(event, "the clipboard command failed")

    eq({ { message = "Not copied: the clipboard command failed", level = vim.log.levels.WARN } }, seen)
  end)

  t.it("a yank into another register, or a delete, shows nothing", function()
    eq({}, notices({ operator = "y", regname = "", regcontents = { "first" }, regtype = "v" }))
    eq({}, notices({ operator = "d", regname = "+", regcontents = { "first" }, regtype = "v" }))
  end)

  t.it("a yank into the clipboard gives the range between its two marks, and any other yank gives none", function()
    local word = { operator = "y", regname = "+", regcontents = { "two" }, regtype = "v" }
    local elsewhere = { operator = "y", regname = "a", regcontents = { "two" }, regtype = "v" }

    eq({ from = { 2, 2 }, to = { 2, 4 }, regtype = "v" }, operator.range(word, { 0, 2, 3, 0 }, { 0, 2, 5, 0 }))
    eq(nil, operator.range(elsewhere, { 0, 2, 3, 0 }, { 0, 2, 5, 0 }))
  end)
end)
