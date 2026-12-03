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

M.inside = function(paths, root, realpath)
  local real = function(path)
    return realpath(vim.fs.normalize(path))
  end
  local folder = real(root) .. "/"
  return vim.tbl_filter(function(path)
    return vim.startswith(path, folder)
  end, vim.tbl_map(real, paths))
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
