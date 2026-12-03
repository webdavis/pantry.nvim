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

local drop = function(cache, id)
  local entry = cache.entries[id]
  cache.entries[id] = nil
  if entry ~= nil and cache.dropped then
    cache.dropped(entry)
  end
end

local forget = function(kind, id)
  for _, cache in ipairs(kept[kind]) do
    drop(cache, id)
  end
end

M.clear = function()
  for _, caches in pairs(kept) do
    for _, cache in ipairs(caches) do
      for id in pairs(cache.entries) do
        drop(cache, id)
      end
    end
  end
end

local group = "pantry.search.cache"

M.detach = function()
  vim.api.nvim_create_augroup(group, {})
end

M.attach = function()
  M.detach()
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
