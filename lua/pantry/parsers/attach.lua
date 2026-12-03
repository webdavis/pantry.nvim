local M = {}

M.new = function(deps)
  local ignore = deps.ignore or { checkhealth = true }
  return function(buf, filetype)
    if ignore[filetype] then
      return
    end
    local language = deps.language_for(filetype) or filetype
    if not deps.start(buf, language) and vim.list_contains(deps.available(), language) then
      deps.queue.add(buf, language)
    end
  end
end

return M
