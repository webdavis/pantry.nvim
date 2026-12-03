local Helpers = require("tests.helpers")
local n = Helpers.n

local Folder = {}

Folder.make = function(names)
  local dir = vim.fn.resolve(vim.fn.tempname())
  vim.fn.mkdir(dir, "p")
  for _, name in ipairs(names) do
    vim.fn.writefile({}, dir .. "/" .. name)
  end
  return dir
end

Folder.browsing = function()
  local screen = Helpers.screen()
  return {
    open = function(dir, name)
      n.command("edit " .. vim.fn.fnameescape(dir .. "/" .. name))
    end,
    press = function(keys)
      Helpers.type_keys(keys)
      return vim.fs.basename(n.api.nvim_buf_get_name(0))
    end,
    message = function()
      return screen.line(n.api.nvim_get_option_value("lines", {}))
    end,
  }
end

return Folder
