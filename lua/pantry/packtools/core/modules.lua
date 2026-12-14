local M = {}

-- A plugin may ship lua/<first>/<second>.lua with no init file, so its folder alone marks it as the owner.
M.new = function(exists)
  local modules = {}
  local missed = {}

  modules.owner = function(entries, name)
    local first = name:match("^[^.]+")
    if missed[first] then
      return nil
    end
    for _, entry in ipairs(entries) do
      if exists(entry, "lua/" .. first .. ".lua") or exists(entry, "lua/" .. first .. "/") then
        return entry
      end
    end
    missed[first] = true
  end

  return modules
end

return M
