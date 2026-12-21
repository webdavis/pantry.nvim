local hover = require("pantry.ansible.project.present.hover")

local M = {}

M.name = function(root, path, host)
  return ("ansible://%s for %s"):format(hover.relative(root, path), host)
end

M.target = function(path)
  return (path:gsub("%.j2$", ""))
end

M.lines = function(result, host)
  if not result.ok then
    return { ("Ansible could not render it for %s: %s"):format(host, result.problem) }
  end
  return vim.split((tostring(result.value):gsub("\n$", "")), "\n")
end

return M
