local M = {}

M.changed = function(previous, schema_by_uri)
  if (not previous and not next(schema_by_uri)) or vim.deep_equal(previous, schema_by_uri) then
    return
  end

  local map = {}
  for uri, schema in pairs(schema_by_uri) do
    local files = map[schema]
    if not files then
      files = {}
      map[schema] = files
    end
    files[#files + 1] = uri:gsub("[*()+]", "\\%0")
  end
  return map
end

return M
