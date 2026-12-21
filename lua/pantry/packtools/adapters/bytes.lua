return function(path)
  local total = 0
  for name, kind in vim.fs.dir(path, { depth = math.huge }) do
    local stat = kind == "file" and vim.uv.fs_lstat(path .. "/" .. name)
    total = total + (stat and stat.size or 0)
  end
  return total
end
