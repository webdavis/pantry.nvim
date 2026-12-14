local M = {}

local fields = {
  {
    field = "keys",
    slots = function(key)
      return vim.tbl_map(function(mode)
        return { id = mode .. " " .. key.lhs, said = ("key %s in mode %s"):format(key.lhs, mode), part = mode }
      end, key.mode)
    end,
    kept = function(key, parts)
      return #parts > 0 and vim.tbl_extend("force", key, { mode = parts }) or nil
    end,
  },
  {
    field = "cmds",
    slots = function(name)
      return { { id = name, said = "command " .. name, part = name } }
    end,
    kept = function(_, parts)
      return parts[1]
    end,
  },
}

local unclaimed = function(entry, field, slots, owners, problems)
  local parts = {}
  for _, slot in ipairs(slots) do
    local owner = owners[slot.id]
    if owner then
      local message = ("%s is already taken by %s"):format(slot.said, owner)
      problems[#problems + 1] = { plugin = entry.name, field = field, message = message }
    else
      owners[slot.id] = entry.name
      parts[#parts + 1] = slot.part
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
          kept[#kept + 1] = claim.kept(item, unclaimed(entry, field, claim.slots(item), owners, problems))
        end
        entry[field] = kept
      end
    end
  end
  return problems
end

return M
