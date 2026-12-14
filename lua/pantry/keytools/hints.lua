local M = {}

local trimmed = function(text)
  return text:match("^%s*(.-)%s*$")
end

local command_of = function(rhs)
  local command = rhs and (rhs:match("^<[Cc][Mm][Dd]>(.*)<[Cc][Rr]>$") or rhs:match("^:(.*)<[Cc][Rr]>$"))
  return command and trimmed(command)
end

M.find = function(command, records)
  command = trimmed(command)
  for _, record in ipairs(records) do
    if command_of(record.id) == command then
      return { mode = record.mode, keys = table.concat(record.keys), desc = record.desc }
    end
  end
end

return M
