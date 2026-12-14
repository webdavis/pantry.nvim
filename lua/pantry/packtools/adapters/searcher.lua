local M = {}

-- LuaJIT leaves this marker in package.loaded when a require fails while the module runs.
local failed_mark = function()
  local name = "pantry.packtools.failed"
  package.preload[name] = function()
    error("")
  end
  pcall(require, name)
  local mark = package.loaded[name]
  package.preload[name], package.loaded[name] = nil, nil
  return mark
end

local mark = failed_mark()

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
      if woken ~= nil and not rawequal(woken, mark) then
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
