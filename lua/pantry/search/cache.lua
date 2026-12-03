local M = {}

local kept = { win = {}, buf = {} }

local new = function(kind)
  return function(dropped)
    local cache = {}
    table.insert(kept[kind], { entries = cache, dropped = dropped })
    return cache
  end
end

M.win, M.buf = new("win"), new("buf")

local forget = function(kind, id)
  for _, cache in ipairs(kept[kind]) do
    local entry = cache.entries[id]
    cache.entries[id] = nil
    if entry ~= nil and cache.dropped then
      cache.dropped(entry)
    end
  end
end

M.attach = function()
  local group = vim.api.nvim_create_augroup("pantry.search.cache", {})
  vim.api.nvim_create_autocmd("WinClosed", {
    group = group,
    callback = function(event)
      forget("win", tonumber(event.match))
    end,
  })
  vim.api.nvim_create_autocmd("BufWipeout", {
    group = group,
    callback = function(event)
      forget("buf", event.buf)
    end,
  })
end

return M
