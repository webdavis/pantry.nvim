local M = {}

M.check = function()
  vim.health.start("pantry")
  local names = vim.tbl_keys(require("pantry").enabled)
  table.sort(names)
  if #names == 0 then
    vim.health.info("No jars were set up through pantry.setup. Turn one on with require('pantry').setup({ rsi = {} }).")
  end
  for _, name in ipairs(names) do
    local jar = require("pantry." .. name)
    if jar.health then
      jar.health()
    elseif not jar.is_enabled then
      vim.health.info(name .. " is set up, state unknown")
    elseif jar.is_enabled() then
      vim.health.ok(name .. " is on")
    else
      vim.health.ok(name .. " is set up and off")
    end
  end
end

return M
