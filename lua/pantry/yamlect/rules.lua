local M = {}

M.compile = function(list, resolve)
  local entries = {}
  for index, rule in ipairs(list) do
    local pattern = rule.glob and vim.glob.to_lpeg(rule.glob)
    entries[#entries + 1] = { index = index, pattern = pattern, name = resolve(rule.type) }
  end
  return { entries = entries }, {}
end

M.match = function(compiled, file)
  local path = file.path
  for _, rule in ipairs(compiled.entries) do
    if not rule.pattern or rule.pattern:match(path) then
      return rule.name, rule.index
    end
  end
end

return M
