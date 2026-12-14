local span = function(ms)
  local seconds = math.floor(ms / 1000)
  local minutes = math.floor(seconds / 60)
  return minutes > 0 and ("%dm%ds"):format(minutes, seconds % 60) or ("%ds"):format(seconds)
end

return function(every, now)
  local started, last = {}, now()
  return function(rows)
    local at, names = now(), {}
    for _, row in ipairs(rows) do
      if row.state == "running" then
        started[row.plugin] = started[row.plugin] or at
        names[#names + 1] = ("%s (%s)"):format(row.plugin, span(at - started[row.plugin]))
      end
    end
    if #names == 0 or at - last < every then
      return nil
    end
    last = at
    return "packtools: still building " .. table.concat(names, ", ")
  end
end
