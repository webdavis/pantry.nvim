return function(port)
  local state = function()
    local read = port.read() or {}
    return { pins = read.pins or {}, history = read.history or {} }
  end

  local change = function(apply)
    local current = state()
    apply(current)
    port.write(current)
  end

  return {
    pin = function(tag)
      change(function(current)
        if not vim.tbl_contains(current.pins, tag) then
          table.insert(current.pins, tag)
        end
      end)
    end,
    unpin = function(tag)
      change(function(current)
        current.pins = vim.tbl_filter(function(pinned)
          return pinned ~= tag
        end, current.pins)
      end)
    end,
    pins = function()
      return state().pins
    end,
    visit = function(tag)
      change(function(current)
        current.history = vim.tbl_filter(function(read)
          return read ~= tag
        end, current.history)
        table.insert(current.history, 1, tag)
        current.history[101] = nil
      end)
    end,
    history = function()
      return state().history
    end,
  }
end
