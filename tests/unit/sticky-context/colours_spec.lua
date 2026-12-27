local t = require("test.testutil")
local colours = require("pantry.sticky-context.read.colours")

local spans_of = function(filetype, lines, line)
  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.api.nvim_buf_call(buf, function()
    vim.cmd("noautocmd setlocal filetype=" .. filetype)
  end)
  local read, spans = pcall(colours.of_line, buf, line)
  vim.api.nvim_buf_delete(buf, { force = true })
  assert(read, spans)
  return spans
end

t.describe("sticky-context line colours", function()
  t.it("colours a Markdown heading whose node runs onto the next line", function()
    local spans = spans_of("markdown", { "## Install", "", "Run it." }, 1)

    t.eq({ from = 0, to = 10, group = "@markup.heading.2.markdown" }, spans[1])
  end)
end)
