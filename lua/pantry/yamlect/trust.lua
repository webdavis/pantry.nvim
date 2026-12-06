local M = {}

local function read_entries(read)
  local ok, text, problem = pcall(read)
  if not ok then
    return nil, type(text) == "string" and text or "could not read trust store"
  end
  if text == nil then
    return nil, problem
  end
  if text == "" then
    return {}
  end
  local decoded, entries = pcall(vim.json.decode, text)
  if not decoded or type(entries) ~= "table" then
    return {}
  end
  for path in pairs(entries) do
    if type(path) ~= "string" then
      return {}
    end
  end
  return entries
end

M.new = function(opts)
  local function save(path, value)
    local entries, problem = read_entries(opts.read)
    if not entries then
      return nil, problem
    end
    entries[path] = value
    return opts.write(vim.json.encode(entries))
  end

  return {
    status = function(path, text)
      local entries, problem = read_entries(opts.read)
      if not entries then
        return nil, problem
      end
      local entry = entries[path]
      if entry and entry == vim.fn.sha256(text) then
        return "trusted"
      end
      return "untrusted"
    end,
    trust = function(path, text)
      return save(path, vim.fn.sha256(text))
    end,
  }
end

return M
