-- A bare name matches any folder of that name, and a path matches that folder and what its globs reach.
local listed = function(path, patterns)
  local folder = vim.fs.dirname(path)
  for _, pattern in ipairs(patterns or {}) do
    local whole = vim.fs.normalize(pattern)
    if not pattern:find("/", 1, true) then
      if vim.fs.basename(folder) == pattern then
        return pattern
      end
    elseif whole == folder or vim.glob.to_lpeg(whole):match(path) then
      return pattern
    end
  end
end

return function(path, rules, folder_facts)
  local folder = vim.fs.dirname(path)
  local name = vim.fs.basename(folder)
  if listed(path, rules.never) then
    return {}
  end
  local always = listed(path, rules.always)
  if always then
    return { make = true, reason = always .. " is in executable.always" }
  elseif vim.tbl_contains(folder_facts.on_path(), folder) then
    return { make = true, reason = name .. " is on your PATH" }
  end
  local executable, plain = folder_facts.other_scripts(path)
  if executable > 0 and plain == 0 then
    return { make = true, reason = ("every other script in %s is"):format(name) }
  elseif executable + plain == 0 then
    return { reason = name .. " has no other script to go by" }
  end
  return {}
end
