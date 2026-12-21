local M = {}

M.question = function(roles)
  if roles then
    return "This runs the project's inventory and plugins, and loads the play's roles for the value. Continue?"
  end
  return "This runs the project's inventory and plugins. Continue?"
end

return M
