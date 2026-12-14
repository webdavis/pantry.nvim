-- A build is due when its plugin is installed at a revision its build has not yet succeeded at.
return function(entries, installed, succeeded)
  local due = {}
  for _, entry in ipairs(entries) do
    local plugin = entry.build and installed[entry.name]
    if plugin and plugin.rev and succeeded[entry.name] ~= plugin.rev then
      due[#due + 1] = { entry = entry, path = plugin.path }
    end
  end
  return due
end
