local M = {}

M.new = function()
  local searcher = {}
  local step

  searcher.remove = function()
    for at, found in ipairs(package.loaders) do
      if found == step then
        table.remove(package.loaders, at)
        return
      end
    end
  end

  searcher.add = function(find)
    searcher.remove()
    step = function(name)
      if not find(name) then
        return nil
      end
      local woken = package.loaded[name]
      if woken ~= nil then
        return function()
          return woken
        end
      end
      for _, other in ipairs(package.loaders) do
        if other ~= step then
          local loaded = other(name)
          if type(loaded) == "function" then
            return loaded
          end
        end
      end
    end
    table.insert(package.loaders, step)
  end

  return searcher
end

return M
