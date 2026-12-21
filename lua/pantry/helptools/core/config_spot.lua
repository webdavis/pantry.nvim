local find = function(lines, pattern)
  for number, line in ipairs(lines) do
    if line:find(pattern) then
      return number
    end
  end
end

-- `files` are the owner's config files as { path, lines }; only files naming the plugin count.
return function(files, plugin, setting)
  local short = vim.pesc((plugin:gsub("%.nvim$", "")))
  local named = "[\"'/]" .. short .. "[\"'.]"
  local leaf = "%f[%w_]" .. vim.pesc(setting:match("([^.]+)$")) .. "%s*="
  local fallback
  for _, file in ipairs(files) do
    local mention = find(file.lines, named)
    if mention then
      local line = find(file.lines, leaf)
      if line then
        return { path = file.path, line = line }
      end
      fallback = fallback or { path = file.path, line = mention }
    end
  end
  return fallback
end
