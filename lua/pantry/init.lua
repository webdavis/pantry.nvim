local M = {}

M.enabled = {}

M.setup = function(config)
  vim.validate("pantry", config, "table", true)
  config = config or {}
  for name, opts in pairs(config) do
    vim.validate("pantry." .. name, opts, "table")
    vim.validate("pantry." .. name .. ".enabled", opts.enabled, "boolean", true)
  end
  for name, opts in pairs(config) do
    if opts.enabled ~= false then
      require("pantry." .. name).setup(opts)
      M.enabled[name] = true
    elseif M.enabled[name] then
      local jar = require("pantry." .. name)
      if jar.disable then
        jar.disable()
      end
      M.enabled[name] = nil
    end
  end
end

return M
