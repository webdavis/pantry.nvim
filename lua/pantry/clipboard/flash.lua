local M = {}

-- Above the 4096 that a plugin's highlight has unless it asks for another.
local PRIORITY = 10000

local unless_off = function(field)
  return function(option)
    if type(option) == "table" and option[field] == false then
      return false
    end
    return option
  end
end

M.for_operator = unless_off("operator")

M.for_paste = unless_off("paste")

M.new = function(namespace, group, highlight)
  local active = {}
  local flasher = {}

  flasher.show = function(buf, range, option)
    if option == false or not range then
      return
    end
    local start = { range.from[1] - 1, range.from[2] }
    local finish = { range.to[1] - 1, range.to[2] }
    local timeout = type(option) == "table" and option.timeout or 200
    local opts = { regtype = range.regtype, inclusive = not range.exclusive, timeout = timeout, priority = PRIORITY }
    for timer in pairs(active) do
      if timer:is_closing() then
        active[timer] = nil
      end
    end
    local timer, clear = highlight(buf, namespace, group, start, finish, opts)
    if timer then
      active[timer] = clear
    end
  end

  flasher.clear = function()
    for timer, clear in pairs(active) do
      if not timer:is_closing() then
        timer:close()
        clear()
      end
    end
    active = {}
  end

  return flasher
end

return M
