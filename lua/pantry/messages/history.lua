local M = {}

local LEVELS = {
  emsg = "error",
  echoerr = "error",
  lua_error = "error",
  rpc_error = "error",
  wmsg = "warn",
}

local HIGHLIGHT_LEVELS = { WarningMsg = "warn", ErrorMsg = "error" }

M.first_highlight_level = function(current, name)
  return current or HIGHLIGHT_LEVELS[name]
end

M.record = function(kind, text, highlighted, added)
  return {
    added = added,
    kind = kind ~= "" and kind or "echo",
    msg = table.concat(text),
    level = LEVELS[kind] or highlighted or "info",
  }
end

M.from_messages = function(output)
  local list = {}
  for line in output:gmatch("[^\n]+") do
    list[#list + 1] = { kind = "", msg = line, level = "info" }
  end
  return list
end

local append_reversed = function(list, entries)
  for i = #entries, 1, -1 do
    list[#list + 1] = entries[i]
  end
end

M.newest_first = function(earlier, entries)
  local list = {}
  append_reversed(list, entries)
  append_reversed(list, earlier)
  return list
end

return M
