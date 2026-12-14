local keys = require("pantry.keytools.core.keys")

local M = {}

local joined = function(record)
  return table.concat(record.keys, "\0")
end

M.new = function(written, typed)
  local by_mode = {}
  for modes, labels in pairs(written or {}) do
    for mode in modes:gmatch(".") do
      by_mode[mode] = by_mode[mode] or {}
      for key, desc in pairs(labels) do
        local label = { mode = mode, keys = vim.tbl_map(typed, keys.split(key)), desc = desc, label = true }
        by_mode[mode][joined(label)] = label
      end
    end
  end

  return function(mode, records)
    local unmapped = vim.deepcopy(by_mode[mode] or {})
    local labelled = vim.tbl_map(function(record)
      local label = record.id ~= nil and unmapped[joined(record)]
      return label and (record.desc or "") == "" and vim.tbl_extend("force", record, { desc = label.desc }) or record
    end, records)
    for _, record in ipairs(records) do
      if record.id ~= nil then
        unmapped[joined(record)] = nil
      end
    end
    return vim.list_extend(vim.tbl_values(unmapped), labelled)
  end
end

return M
