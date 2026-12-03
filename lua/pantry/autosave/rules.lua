local M = {}

local under_any = function(path, patterns)
  for _, pattern in ipairs(patterns or {}) do
    if vim.glob.to_lpeg(vim.fs.normalize(pattern)):match(path) then
      return true
    end
  end
  return false
end

local hold = function(reason)
  return { saves = false, reason = reason }
end

M.new = function(probe)
  local rules = {}

  rules.decide = function(buf, config)
    local chosen = config.when and config.when(buf)
    if chosen ~= nil then
      return { saves = chosen == true, reason = "when decided" }
    end
    local path = probe.path(buf)
    local operation = probe.git_operation(path)
    if operation then
      return hold(("a git %s is in progress"):format(operation))
    elseif probe.has_conflict_markers(buf) then
      return hold("the buffer has conflict markers")
    elseif under_any(path, config.paths.off) then
      return hold("the file is under paths.off")
    elseif #(config.paths.on or {}) > 0 and not under_any(path, config.paths.on) then
      return hold("the file is outside paths.on")
    end
    return { saves = true, reason = "no rule holds it" }
  end

  return rules
end

return M
