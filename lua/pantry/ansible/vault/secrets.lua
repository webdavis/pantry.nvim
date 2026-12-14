local M = {}

M.new = function(deps)
  local secrets = {}

  secrets.source = function(root)
    if deps.has_password_source(root) then
      return {}
    end
  end

  return secrets
end

return M
