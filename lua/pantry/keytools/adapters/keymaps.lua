local keys = require("pantry.keytools.core.keys")

local M = {}

local script = function(sid)
  local found = sid > 0 and vim.fn.getscriptinfo({ sid = sid })[1]
  return found and found.name or nil
end

local runtime_file = function(file)
  local found = file:match("^vim/") and vim.env.VIMRUNTIME .. "/lua/" .. file .. ".lua"
  return found and vim.uv.fs_stat(found) and found or file
end

local origin = function(map)
  if not map.callback then
    return map.rhs, script(map.sid), (map.lnum or 0) > 0 and map.lnum or nil
  end
  local defined = debug.getinfo(map.callback, "S")
  local file = runtime_file((defined.source:gsub("^@", "")))
  return ("%s:%d"):format(file, defined.linedefined), file, defined.linedefined
end

local record = function(mode, map)
  local id, source, line = origin(map)
  return {
    mode = mode,
    keys = keys.split(vim.fn.keytrans(map.lhsraw)),
    desc = map.desc,
    id = id,
    source = source,
    line = line,
    buffer = map.buffer ~= 0 and map.buffer or nil,
  }
end

M.capture = function(modes, buffer)
  local captured = {}
  for _, mode in ipairs(modes) do
    for _, map in ipairs(vim.api.nvim_get_keymap(mode)) do
      captured[#captured + 1] = { mode = mode, map = map }
    end
    for _, map in ipairs(buffer and vim.api.nvim_buf_get_keymap(buffer, mode) or {}) do
      captured[#captured + 1] = { mode = mode, map = map }
    end
  end
  return captured
end

M.records = function(captured)
  return vim.tbl_map(function(one)
    return record(one.mode, one.map)
  end, captured)
end

M.read = function(modes, buffer)
  return M.records(M.capture(modes, buffer))
end

return M
