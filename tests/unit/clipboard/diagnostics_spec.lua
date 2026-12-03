local t = require("test.testutil")
local Clipboard = require("tests.helpers.clipboard")
local copies = require("pantry.clipboard.diagnostics")
local eq = t.eq

local namespace = vim.api.nvim_create_namespace("pantry.clipboard.tests")

local with_diagnostics = function(diagnostics, cursor)
  local buf = Clipboard.buffer({ "one", "two", "three" }, cursor)
  vim.diagnostic.set(namespace, buf, diagnostics)
  return { buf = buf, cursor = cursor }
end

local found = {
  { lnum = 1, col = 0, message = "unused variable" },
  { lnum = 1, col = 2, message = "missing return" },
  { lnum = 2, col = 4, message = "undefined global" },
}

t.describe("clipboard diagnostics", function()
  Clipboard.wipe_buffers_after_each()

  t.it("diagnostic copies the diagnostics on the cursor line, or says there are none", function()
    local copy = copies.diagnostic

    eq("unused variable\nmissing return", copy.text(with_diagnostics(found, { 2, 0 })))
    eq({ nil, "no diagnostic on this line" }, { copy.text(with_diagnostics(found, { 1, 0 })) })
  end)

  t.it("diagnostics copies every diagnostic in the buffer with its line and column, or says there are none", function()
    local copy = copies.diagnostics
    local all = "2:1: unused variable\n2:3: missing return\n3:5: undefined global"

    eq(all, copy.text(with_diagnostics(found, { 1, 0 })))
    eq({ nil, "no diagnostic in this buffer" }, { copy.text(with_diagnostics({}, { 1, 0 })) })
  end)
end)
