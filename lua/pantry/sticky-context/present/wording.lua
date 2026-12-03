local M = {}

local counted = function(count, singular, plural)
  return ("%d %s"):format(count, count == 1 and singular or plural)
end

local joined = function(parts)
  local kept = {}
  for _, part in ipairs(parts) do
    if part then
      kept[#kept + 1] = part
    end
  end
  return table.concat(kept, " · ")
end

local WORDS = {
  problems = function(value)
    return joined({
      value.errors > 0 and counted(value.errors, "error", "errors") or nil,
      value.warnings > 0 and counted(value.warnings, "warning", "warnings") or nil,
    })
  end,
  notes = function(value)
    return joined({
      value.todo > 0 and ("%d TODO"):format(value.todo) or nil,
      value.fixme > 0 and ("%d FIXME"):format(value.fixme) or nil,
    })
  end,
  nesting = function(value)
    return ("nesting %d"):format(value)
  end,
  complexity = function(value)
    return ("complexity %d"):format(value)
  end,
  exits = function(value)
    return counted(value, "exit point", "exit points")
  end,
}

M.of = function(fact)
  return WORDS[fact.name](fact.value)
end

return M
