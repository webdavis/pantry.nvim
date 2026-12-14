local M = {}

local FIELDS_BEFORE_PATH = { ["1"] = 8, ["2"] = 9, u = 10 }

local letter = function(status)
  if status:find("D") then
    return "D"
  end
  local staged = status:sub(1, 1)
  return staged ~= "." and staged or status:sub(2, 2)
end

M.files = function(output, root)
  local files = {}
  local is_old_name = false
  for entry in (output or ""):gmatch("[^%z]+") do
    local kind = entry:sub(1, 1)
    local fields = FIELDS_BEFORE_PATH[kind]
    if is_old_name then
      is_old_name = false
    elseif kind == "?" then
      table.insert(files, { path = root .. "/" .. entry:sub(3), status = "?" })
    elseif fields then
      local path = entry:match("^" .. ("%S+ "):rep(fields) .. "(.*)$")
      table.insert(files, { path = root .. "/" .. path, status = letter(entry:sub(3, 4)) })
      is_old_name = kind == "2"
    end
  end
  return files
end

M.branch = function(output)
  local head = (output or ""):match("# branch%.head ([^%z]+)")
  if not head then
    return nil
  end
  local commit = output:match("# branch%.oid ([^%z]+)")
  if head == "(detached)" then
    return "detached at " .. commit:sub(1, 7)
  elseif commit == "(initial)" then
    return head .. " (no commits)"
  end
  local ahead, behind = output:match("# branch%.ab %+(%d+) %-(%d+)")
  local counts = { head }
  if ahead and ahead ~= "0" then
    table.insert(counts, "↑" .. ahead)
  end
  if behind and behind ~= "0" then
    table.insert(counts, "↓" .. behind)
  end
  return table.concat(counts, " ")
end

return M
