local M = {}

local defaults = { modes = { "n", "x", "o" }, record = false, lint = { "clash" } }
local readable = { n = true, x = true, o = true, i = true, t = true }

M.resolve = function(opts)
  vim.validate("pantry.keytools", opts, "table", true)
  opts = opts or {}
  vim.validate("pantry.keytools.modes", opts.modes, vim.islist, true, "a list of modes")
  for index, mode in ipairs(opts.modes or {}) do
    vim.validate(("pantry.keytools.modes[%d]"):format(index), mode, function(letter)
      return readable[letter] == true
    end, 'one of "n", "x", "o", "i", "t"')
  end
  vim.validate("pantry.keytools.record", opts.record, "boolean", true)
  vim.validate("pantry.keytools.lint", opts.lint, vim.islist, true, "a list of check names")
  return vim.tbl_deep_extend("force", defaults, opts)
end

return M
