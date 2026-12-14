local t = require("test.testutil")

local keymap = require("pantry.packtools.adapters.keymap")

local mapping = function()
  return { mode = { "n", "x" }, lhs = ",k", opts = {}, callback = function() end }
end

t.describe("packtools keymap", function()
  t.after_each(function()
    pcall(vim.keymap.del, { "n", "x" }, ",k")
  end)

  t.it("removes a key it mapped in each of its modes", function()
    local mapped = mapping()
    keymap.map(mapped)

    keymap.unmap(mapped)

    t.eq({ "", "" }, { vim.fn.maparg(",k", "n"), vim.fn.maparg(",k", "x") })
  end)

  t.it("leaves a key the user has mapped again since", function()
    local mapped = mapping()
    keymap.map(mapped)
    vim.keymap.set("n", ",k", "dd")

    keymap.unmap(mapped)

    t.eq({ "dd", "" }, { vim.fn.maparg(",k", "n"), vim.fn.maparg(",k", "x") })
  end)
end)
