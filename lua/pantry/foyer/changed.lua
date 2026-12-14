local M = {}

local letter = function(status)
  if status == "??" then
    return "?"
  end
  local staged = status:sub(1, 1)
  return staged ~= " " and staged or status:sub(2, 2)
end

M.files = function(output, root)
  local files = {}
  local is_old_name = false
  for entry in (output or ""):gmatch("[^%z]+") do
    local status = entry:sub(1, 2)
    if is_old_name then
      is_old_name = false
    elseif status ~= "##" then
      table.insert(files, { path = root .. "/" .. entry:sub(4), status = letter(status) })
      is_old_name = status:find("[RC]") ~= nil
    end
  end
  return files
end

M.branch = function(output)
  local line = (output or ""):match("^## ([^%z]+)")
  if not line then
    return nil
  end
  line = line:gsub("^No commits yet on ", "")
  local text = line:match("^(.-)%.%.%.") or line
  local ahead, behind = tonumber(line:match("ahead (%d+)")), tonumber(line:match("behind (%d+)"))
  return text .. (ahead and (" ↑" .. ahead) or "") .. (behind and (" ↓" .. behind) or "")
end

return M
