return function(dir)
  if not dir then
    return nil
  end
  local names = {}
  for name, kind in vim.fs.dir(dir) do
    if kind == "file" and name:match("%.lua$") then
      names[#names + 1] = name:gsub("%.lua$", "")
    end
  end
  table.sort(names)
  return names
end
