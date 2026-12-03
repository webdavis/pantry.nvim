local M = {}

M.rank = function(changed, recent, limit)
  local ranked, seen = {}, {}
  local add = function(row)
    if not seen[row.path] and #ranked < limit then
      seen[row.path] = true
      table.insert(ranked, row)
    end
  end
  vim.iter(changed):each(add)
  for _, path in ipairs(recent) do
    add({ path = path })
  end
  return ranked
end

M.display = function(path, root)
  local directory = vim.fs.dirname(path)
  local inside = vim.fs.relpath(root, directory) or directory
  return vim.fs.basename(path), inside == "." and "" or inside .. "/"
end

M.key = function(index)
  return { key = tostring(index), label = tostring(index) }
end

return M
