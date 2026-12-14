local M = {}

local defaults = { modes = { "n", "x", "o" } }

M.resolve = function(opts)
  opts = opts or {}
  vim.validate("pantry.keytools.modes", opts.modes, vim.islist, true, "a list of modes")
  return vim.tbl_deep_extend("force", defaults, opts)
end

return M
