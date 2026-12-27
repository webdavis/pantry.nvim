local M = {}

local alone = function(desc, from, to)
  local before, after = desc:sub(from - 1, from - 1), desc:sub(to + 1, to + 1)
  return (before == "" or before == " ") and (after == "" or after == " ")
end

local template = function(desc, part)
  local found
  local from, to = desc:find(part, 1, true)
  while from do
    if alone(desc, from, to) then
      if found then
        return nil
      end
      found = desc:sub(1, from - 1) .. "\0" .. desc:sub(to + 1)
    end
    from, to = desc:find(part, from + 1, true)
  end
  return found
end

local part_of = function(key)
  local before, number, after = key:match("^(%D*)(%d+)(%D*)$")
  if number then
    return number, before .. "\0" .. after
  end
  return key, "\0"
end

local id_of = function(row)
  local part, shape = part_of(row.key)
  local desc = row.kind == "mapping" and row.desc and template(row.desc, part)
  return desc and table.concat({ row.group or "most", row.owner or "", shape, desc }, "\1")
end

local without_key = function(desc)
  return vim.trim((desc:gsub("%s*%z%s*", " ")))
end

local keys_of = function(fold)
  local keys, numbered = {}, {}
  for _, member in ipairs(fold) do
    local part = part_of(member.key)
    keys[#keys + 1] = member.key
    numbered[#numbered + 1] = part:match("^%d+$") and { number = tonumber(part), key = member.key } or nil
  end
  table.sort(numbered, function(a, b)
    return a.number < b.number
  end)
  local first, last = numbered[1], numbered[#numbered]
  if #numbered >= 3 and #numbered == #fold and last.number - first.number == #fold - 1 then
    return { first.key, last.key, range = true }
  end
  return keys
end

M.rows = function(rows)
  local folds, ids = {}, {}
  for _, row in ipairs(rows) do
    local id = id_of(row)
    ids[row] = id
    if id then
      folds[id] = folds[id] or {}
      table.insert(folds[id], row)
    end
  end
  local shown = {}
  for _, row in ipairs(rows) do
    local fold = folds[ids[row]]
    if not fold or #fold < 2 then
      shown[#shown + 1] = row
    elseif fold[1] == row then
      local desc = without_key(template(row.desc, (part_of(row.key))))
      local combined = vim.tbl_extend("force", row, { desc = desc, folded = keys_of(fold) })
      for i = 2, #fold do
        if fold[i].uses then
          combined.uses = (combined.uses or 0) + fold[i].uses
        end
      end
      shown[#shown + 1] = combined
    end
  end
  return shown
end

return M
