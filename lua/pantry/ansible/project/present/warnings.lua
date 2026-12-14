local M = {}

local TEXT = {
  no_handler = "No handler named %s",
}

M.message = function(warning)
  return TEXT[warning.kind]:format(warning.name)
end

return M
