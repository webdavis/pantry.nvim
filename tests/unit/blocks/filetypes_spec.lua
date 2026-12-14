local t = require("test.testutil")
local blocks = require("pantry.blocks")

local kinds_in = function(filetype, lines, cursor)
  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.api.nvim_buf_call(buf, function()
    vim.cmd("noautocmd setlocal filetype=" .. filetype)
  end)
  local read, chain = pcall(blocks.chain, buf, cursor)
  vim.api.nvim_buf_delete(buf, { force = true })
  assert(read, chain)
  return vim.tbl_map(function(scope)
    return scope.kind
  end, chain)
end

t.describe("blocks filetypes", function()
  t.it("reads a ps1 buffer with the powershell parser", function()
    local kinds = kinds_in("ps1", { "function Greet {", "  'hello'", "}" }, { 2, 2 })

    t.eq({ "function" }, kinds)
  end)

  t.it("reads a tex buffer with the latex parser", function()
    local kinds = kinds_in("tex", { "\\section{Intro}", "text" }, { 2, 0 })

    t.eq({ "section" }, kinds)
  end)

  t.it("reads a plaintex buffer with the latex parser", function()
    local kinds = kinds_in("plaintex", { "\\section{Intro}", "text" }, { 2, 0 })

    t.eq({ "section" }, kinds)
  end)
end)
