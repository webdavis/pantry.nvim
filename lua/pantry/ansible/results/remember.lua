local options_core = require("pantry.ansible.results.core.options")

local M = {}

local KEEP = 100

local same = function(record, target)
  return type(record) == "table" and record.root == target.root and record.path == target.path
end

M.new = function(store)
  local remember = {}

  remember.get = function(target)
    for _, record in ipairs(store.read()) do
      if same(record, target) then
        return options_core.restore(record.options)
      end
    end
    return options_core.new()
  end

  remember.set = function(target, options)
    local records = vim.tbl_filter(function(record)
      return type(record) == "table" and not same(record, target)
    end, store.read())
    table.insert(records, 1, { root = target.root, path = target.path, options = options_core.saved(options) })
    store.write(vim.list_slice(records, 1, KEEP))
  end

  return remember
end

return M
