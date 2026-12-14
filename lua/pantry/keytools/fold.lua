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

local named = function(parts)
  local numbers = {}
  for _, part in ipairs(parts) do
    numbers[#numbers + 1] = part:match("^%d+$") and tonumber(part)
  end
  table.sort(numbers)
  if #numbers < 3 or #numbers < #parts or numbers[#numbers] - numbers[1] ~= #numbers - 1 then
    return table.concat(parts, " ")
  end
  return numbers[1] .. " to " .. numbers[#numbers]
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
      local parts = vim.tbl_map(function(member)
        return (part_of(member.key))
      end, fold)
      local desc = template(row.desc, (part_of(row.key))):gsub("%z", function()
        return named(parts)
      end)
      shown[#shown + 1] = vim.tbl_extend("force", row, { desc = desc, folded = true })
    end
  end
  return shown
end

return M
