return function(path)
  local ok, text = pcall(vim.fn.readfile, path)
  local okj, data = pcall(vim.json.decode, ok and table.concat(text, "\n") or "")
  return okj and type(data) == "table" and data or {}
end
