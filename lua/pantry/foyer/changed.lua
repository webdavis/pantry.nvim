local M = {}

local word = function(status)
  if status == "??" then
    return "new"
  elseif status:find("[RC]") then
    return "renamed"
  elseif status:find("D") then
    return "deleted"
  elseif status:sub(1, 1) == "A" then
    return "new"
  elseif status:sub(2, 2) == " " then
    return "staged"
  end
  return "modified"
end

M.files = function(output, root)
  local files = {}
  local is_old_name = false
  for entry in (output or ""):gmatch("[^%z]+") do
    local status = entry:sub(1, 2)
    if is_old_name then
      is_old_name = false
    elseif status ~= "##" then
      table.insert(files, { path = root .. "/" .. entry:sub(4), status = vim.trim(status), word = word(status) })
      is_old_name = status:find("[RC]") ~= nil
    end
  end
  return files
end

local branch_line = function(output)
  return (output or ""):match("^## ([^%z]+)")
end

M.branch = function(output)
  local line = branch_line(output)
  if line then
    line = line:gsub("^No commits yet on ", "")
    return line:match("^(.-)%.%.%.") or line
  end
end

M.tracking = function(output)
  local line = branch_line(output)
  if line and line:find("%.%.%.") and not line:find("%[gone%]$") then
    return { ahead = tonumber(line:match("ahead (%d+)")) or 0, behind = tonumber(line:match("behind (%d+)")) or 0 }
  end
end

M.ordered = function(files, with_untracked)
  local is_untracked = function(file)
    return file.status == "??"
  end
  local is_tracked = function(file)
    return not is_untracked(file)
  end
  local tracked = vim.tbl_filter(is_tracked, files)
  return with_untracked and vim.list_extend(tracked, vim.tbl_filter(is_untracked, files)) or tracked
end

return M
