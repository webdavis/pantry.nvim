local or_miss = require("pantry.clipboard.or_miss")

local message = function(diagnostic)
  return diagnostic.message
end

local placed_message = function(diagnostic)
  return ("%d:%d: %s"):format(diagnostic.lnum + 1, diagnostic.col + 1, diagnostic.message)
end

return {
  diagnostic = {
    desc = "Copy the diagnostics on the line",
    text = function(ctx)
      local found = ctx.read_diagnostics(ctx.buf, { lnum = ctx.cursor[1] - 1 })
      return or_miss(table.concat(vim.tbl_map(message, found), "\n"), "no diagnostic on this line")
    end,
  },
  diagnostics = {
    desc = "Copy every diagnostic in the buffer",
    text = function(ctx)
      local found = ctx.read_diagnostics(ctx.buf)
      return or_miss(table.concat(vim.tbl_map(placed_message, found), "\n"), "no diagnostic in this buffer")
    end,
  },
}
