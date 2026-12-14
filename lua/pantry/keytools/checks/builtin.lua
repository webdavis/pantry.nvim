local M = {}

local named = function(keys)
  return (table.concat(keys, "\0"):gsub("<[^>]+>", string.lower))
end

local under = function(root, source)
  return root ~= nil and source ~= nil and source:sub(1, #root + 1) == root .. "/"
end

local default_marker = function(record)
  return record.source == nil and (record.desc or ""):match("^:help %S+%-default$") ~= nil
end

M.new = function(builtins, runtime)
  local check = {}

  check.findings = function(key_table, mode, buffer)
    local own = {}
    for _, record in ipairs(builtins) do
      if record.mode == mode then
        own[named(record.keys)] = record.desc
      end
    end
    local findings = {}
    for _, record in ipairs(key_table.records(mode, buffer)) do
      local written = table.concat(record.keys)
      local desc = own[named(record.keys)]
      if desc and not under(runtime, record.source) and not default_marker(record) then
        findings[#findings + 1] = {
          check = "builtin",
          mode = mode,
          keys = written,
          source = record.source,
          message = ("%s takes over Neovim's own key: %s"):format(written, desc),
        }
      end
    end
    return findings
  end

  return check
end

return M
