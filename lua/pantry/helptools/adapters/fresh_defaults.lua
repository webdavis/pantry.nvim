local dir, main, module, root = _G.arg[1], _G.arg[2], _G.arg[3], _G.arg[4]
vim.opt.rtp:prepend(root)
vim.opt.rtp:prepend(dir)
local own = vim.tbl_extend("force", {}, require(module))
require(main).setup({})
local values = {}
for key, value in pairs(require(module)) do
  if own[key] == nil then
    values[key] = value
  end
end
local rows = vim.tbl_filter(function(row)
  return pcall(vim.json.encode, row)
end, require("pantry.helptools.core.settings")(values))
io.stdout:write(vim.json.encode(rows))
