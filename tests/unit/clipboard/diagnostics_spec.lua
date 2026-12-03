local t = require("test.testutil")
local copies = require("pantry.clipboard.diagnostics")
local eq = t.eq

local make_sut = function(diagnostics, cursor)
  return {
    cursor = cursor,
    read_diagnostics = function(_, opts)
      if not opts then
        return diagnostics
      end
      return vim.tbl_filter(function(item)
        return item.lnum == opts.lnum
      end, diagnostics)
    end,
  }
end

local found = {
  { lnum = 1, col = 0, message = "unused variable" },
  { lnum = 1, col = 2, message = "missing return" },
  { lnum = 2, col = 4, message = "undefined global" },
}

t.describe("clipboard diagnostics", function()
  t.it("diagnostic copies the diagnostics on the cursor line, or says there are none", function()
    local copy = copies.diagnostic
    local on_line, off_line = make_sut(found, { 2, 0 }), make_sut(found, { 1, 0 })

    local text = copy.text(on_line)
    local missing = { copy.text(off_line) }

    eq("unused variable\nmissing return", text)
    eq({ nil, "no diagnostic on this line" }, missing)
  end)

  t.it("diagnostics copies every diagnostic in the buffer with its line and column, or says there are none", function()
    local copy = copies.diagnostics
    local ctx, empty = make_sut(found), make_sut({})

    local text = copy.text(ctx)
    local missing = { copy.text(empty) }

    eq("2:1: unused variable\n2:3: missing return\n3:5: undefined global", text)
    eq({ nil, "no diagnostic in this buffer" }, missing)
  end)
end)
