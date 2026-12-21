local M = {}

local fields = {
  {
    field = "keys",
    parts = function(key)
      return key.mode
    end,
    id = function(key, mode)
      return mode .. " " .. key.lhs
    end,
    said = function(key, mode)
      return ("key %s in mode %s"):format(key.lhs, mode)
    end,
    kept = function(key, parts)
      if #parts > 0 then
        key.mode = parts
        return key
      end
    end,
  },
  {
    field = "cmds",
    parts = function(name)
      return { name }
    end,
    id = function(name)
      return name
    end,
    said = function(name)
      return "command " .. name
    end,
    kept = function(_, parts)
      return parts[1]
    end,
  },
}

local unclaimed = function(entry, claim, item, owners, problems)
  local parts = {}
  for _, part in ipairs(claim.parts(item)) do
    local id = claim.id(item, part)
    local owner = owners[id]
    if owner then
      local message = ("%s is already taken by %s"):format(claim.said(item, part), owner)
      problems[#problems + 1] = { plugin = entry.name, field = claim.field, message = message }
    else
      owners[id] = entry.name
      parts[#parts + 1] = part
    end
  end
  return parts
end

M.settle = function(entries)
  local problems = {}
  for _, claim in ipairs(fields) do
    local field = claim.field
    local owners = {}
    for _, entry in ipairs(entries) do
      if entry[field] then
        local kept = {}
        for _, item in ipairs(entry[field]) do
          kept[#kept + 1] = claim.kept(item, unclaimed(entry, claim, item, owners, problems))
        end
        entry[field] = kept
      end
    end
  end
  return problems
end

return M
