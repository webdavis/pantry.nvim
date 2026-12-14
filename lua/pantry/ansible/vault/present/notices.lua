local M = {}

local because = function(problem)
  if problem.wrong then
    return "wrong vault password"
  elseif problem.none then
    return "no vault password"
  elseif problem.line_break then
    return "a vault password cannot contain a line break"
  end
  return problem.reason
end

M.not_opened = function(name, problem)
  return ("ansible: %s stays encrypted: %s"):format(name, because(problem))
end

M.not_saved = function(name, problem)
  return ("ansible: %s is not saved, the file is unchanged: %s"):format(name, because(problem))
end

M.no_append = function()
  return "ansible: a vault is not appended to another file."
end

M.ask = function(label)
  return label == "default" and "Vault password: " or ("Vault password for %s: "):format(label)
end

M.dropped = function(names)
  local several = #names > 1
  return ("ansible: closed the decrypted %s; %s unsaved changes are lost."):format(
    table.concat(names, ", "),
    several and "their" or "its"
  )
end

M.value_not_written = function()
  return "ansible: a decrypted value is not written to a file."
end

return M
