local sequence = require("pantry.keytools.sequence")

local M = {}

local script = function(sid)
  local found = sid > 0 and vim.fn.getscriptinfo({ sid = sid })[1]
  return found and found.name or nil
end

local origin = function(map)
  if not map.callback then
    return map.rhs, script(map.sid)
  end
  local defined = debug.getinfo(map.callback, "S")
  local file = defined.source:gsub("^@", "")
  return ("%s:%d"):format(file, defined.linedefined), file
end

local record = function(mode, map)
  local id, source = origin(map)
  return {
    mode = mode,
    keys = sequence.split(vim.fn.keytrans(map.lhsraw)),
    desc = map.desc,
    id = id,
    source = source,
  }
end

M.read = function(modes)
  local records = {}
  for _, mode in ipairs(modes) do
    for _, map in ipairs(vim.api.nvim_get_keymap(mode)) do
      records[#records + 1] = record(mode, map)
    end
  end
  return records
end

return M
