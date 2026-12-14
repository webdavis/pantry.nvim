local M = {}

local trimmed = function(text)
  return text:match("^%s*(.-)%s*$")
end

local command_of = function(rhs)
  local command = rhs and (rhs:match("^<[Cc][Mm][Dd]>(.*)<[Cc][Rr]>$") or rhs:match("^:(.*)<[Cc][Rr]>$"))
  return command and trimmed(command)
end

local better = function(record, than)
  if not than then
    return true
  end
  if (record.buffer ~= nil) ~= (than.buffer ~= nil) then
    return record.buffer ~= nil
  end
  return #record.keys < #than.keys
end

M.find = function(command, records)
  command = trimmed(command)
  local found
  for _, record in ipairs(records) do
    if command_of(record.id) == command and better(record, found) then
      found = record
    end
  end
  return found and { mode = found.mode, keys = table.concat(found.keys), desc = found.desc }
end

return M
