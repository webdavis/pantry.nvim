local M = {}

local denied = "deny"

local function valid_hash(value)
  return type(value) == "string" and #value == 64 and not value:find("[^0-9a-f]")
end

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
  for path, value in pairs(entries) do
    if type(path) ~= "string" then
      return {}
    end
    if value ~= denied and not valid_hash(value) then
      entries[path] = denied
    end
  end
  return entries
end

M.new = function(opts)
  local folder_prefixes = {}
  for _, folder in ipairs(opts.trusted_folders or {}) do
    if vim.startswith(folder, "/") or folder:match("^%a:/") then
      folder_prefixes[#folder_prefixes + 1] = folder:gsub("/+$", "") .. "/"
    end
  end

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
      if entry == denied then
        return "denied"
      end
      for _, prefix in ipairs(folder_prefixes) do
        if vim.startswith(path, prefix) then
          return "trusted"
        end
      end
      if entry and entry == vim.fn.sha256(text) then
        return "trusted"
      end
      return "untrusted"
    end,
    trust = function(path, text)
      return save(path, vim.fn.sha256(text))
    end,
    deny = function(path)
      return save(path, denied)
    end,
  }
end

return M
