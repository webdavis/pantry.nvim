local status = require("pantry.search.status")

local M = {}

M.text = function(view)
  return " " .. status.text(view) .. " "
end

return M
