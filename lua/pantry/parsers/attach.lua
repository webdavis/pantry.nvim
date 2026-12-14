local M = {}

M.new = function(deps)
  local skip = deps.skip or { "checkhealth" }
  return function(buf, filetype)
    if vim.list_contains(skip, filetype) then
      return
    end
    local language = deps.language_for(filetype) or filetype
    if not deps.start(buf, language) and vim.list_contains(deps.available(), language) then
      deps.queue.add(buf, language)
    end
  end
end

return M
