local M = {}

local drop = function(cache, id)
  local entry = cache.entries[id]
  cache.entries[id] = nil
  if entry ~= nil and cache.dropped then
    cache.dropped(entry)
  end
end

local group = "pantry.search.cache"

M.new = function()
  local kept = { win = {}, buf = {} }
  local registry = {}

  local register = function(kind, dropped)
    local entries = {}
    table.insert(kept[kind], { entries = entries, dropped = dropped })
    return entries
  end

  registry.win = function(dropped)
    return register("win", dropped)
  end

  registry.buf = function(dropped)
    return register("buf", dropped)
  end

  local forget = function(kind, id)
    for _, cache in ipairs(kept[kind]) do
      drop(cache, id)
    end
  end

  registry.clear = function()
    for _, caches in pairs(kept) do
      for _, cache in ipairs(caches) do
        for id in pairs(cache.entries) do
          drop(cache, id)
        end
      end
    end
  end

  registry.detach = function()
    pcall(vim.api.nvim_del_augroup_by_name, group)
  end

  registry.attach = function()
    local id = vim.api.nvim_create_augroup(group, {})
    vim.api.nvim_create_autocmd("WinClosed", {
      group = id,
      callback = function(event)
        forget("win", tonumber(event.match))
      end,
    })
    vim.api.nvim_create_autocmd("BufWipeout", {
      group = id,
      callback = function(event)
        forget("buf", event.buf)
      end,
    })
  end

  return registry
end

return M
