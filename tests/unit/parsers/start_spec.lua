local t = require("test.testutil")
local start = require("pantry.parsers.start")
local eq = t.eq

local scratch = function()
  return vim.api.nvim_create_buf(false, true)
end

t.describe("parsers start", function()
  t.after_each(function()
    vim.cmd("silent! only | silent! %bwipeout!")
  end)

  t.it("a buffer with a loaded parser gets highlighting and treesitter indent", function()
    local buf = scratch()

    local started = start(buf, "c")

    eq(true, started)
    eq(true, vim.treesitter.highlighter.active[buf] ~= nil)
    eq("v:lua.require'nvim-treesitter'.indentexpr()", vim.bo[buf].indentexpr)
  end)

  t.it("only the windows showing the buffer get treesitter folds", function()
    local buf = scratch()
    local other = vim.api.nvim_get_current_win()
    vim.cmd("split")
    vim.api.nvim_win_set_buf(0, buf)

    start(buf, "c")

    eq({ "expr", "v:lua.vim.treesitter.foldexpr()" }, { vim.wo.foldmethod, vim.wo.foldexpr })
    eq("manual", vim.wo[other].foldmethod)
  end)

  t.it("a buffer whose language has no parser is left alone", function()
    local buf = scratch()

    local started = start(buf, "language_with_no_parser")

    eq(false, started)
    eq("", vim.bo[buf].indentexpr)
  end)
end)
