local M = {}

local function read_entries(read)
  local text, problem = read()
  if text == nil then
    return nil, problem
  end
  if text == "" then
    return {}
  end
  return vim.json.decode(text)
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
