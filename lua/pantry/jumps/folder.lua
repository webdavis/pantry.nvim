local M = {}

local skipped_extensions = {}
local extensions =
  "png jpg jpeg gif webp ico icns pdf zip gz tar tgz xz dmg mp3 mp4 mov woff woff2 ttf otf lock swp swo"
for extension in extensions:gmatch("%S+") do
  skipped_extensions[extension] = true
end

local skipped_names = {
  [".DS_Store"] = true,
  ["lazy-lock.json"] = true,
  ["package-lock.json"] = true,
  ["pnpm-lock.yaml"] = true,
}

local skipped = function(name)
  return skipped_names[name] or skipped_extensions[(name:match("%.([^.]+)$") or ""):lower()]
end

local sort_key = function(name)
  return (name:lower():gsub("%d+", function(digits)
    return ("0"):rep(math.max(0, 20 - #digits)) .. digits
  end))
end

local before = function(a, b)
  local key_a, key_b = sort_key(a), sort_key(b)
  if key_a ~= key_b then
    return key_a < key_b
  end
  return a < b
end

M.listed = function(names, current, ignored)
  local kept = {}
  for _, name in ipairs(names) do
    if name == current or not (skipped(name) or ignored[name]) then
      kept[#kept + 1] = name
    end
  end
  table.sort(kept, before)
  return kept
end

M.target = function(names, current, offset)
  local index
  for i, name in ipairs(names) do
    if name == current then
      index = i
      break
    end
  end
  if not index then
    local preceding = 0
    for _, name in ipairs(names) do
      if before(name, current) then
        preceding = preceding + 1
      end
    end
    index = offset > 0 and preceding or preceding + 1
  end
  return math.min(math.max(index + offset, 1), #names)
end

M.destination = function(found, current, ignored, offset)
  local names = M.listed(found, current, ignored)
  if #names == 0 then
    return
  end
  local index = M.target(names, current, offset)
  local name = names[index]
  local message = ("%d/%d %s"):format(index, #names, name)
  if name == current then
    local edge = offset > 0 and "last" or "first"
    return nil, message .. (" (%s file)"):format(edge)
  end
  return name, message
end

M.empty_message = function(dir)
  return "No files in " .. dir
end

return M
