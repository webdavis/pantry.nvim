return function(port, plugin_command)
  local counts
  local all = function()
    counts = counts or port.read() or {}
    return counts
  end
  return {
    counts = all,
    ran = function(line)
      local name = line:match("^[%s%d,;.$'<>%%+-]*(%u[%w]*)")
      if name and plugin_command(name) then
        all()[name] = (all()[name] or 0) + 1
      end
    end,
    save = function()
      if counts then
        port.write(counts)
      end
    end,
  }
end
