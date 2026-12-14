local order = require("pantry.keytools.core.menu.order")

local M = {}

local with = function(keys, key)
  local longer = { unpack(keys) }
  longer[#longer + 1] = key
  return longer
end

M.of = function(keys, entries, follow, usage, row_order)
  local function reached(below_keys, entry, found)
    found[#found + 1] = entry.mapping
    local longer = with(below_keys, entry.key)
    for _, below in ipairs(entry.longer and follow(longer) or {}) do
      reached(longer, below, found)
    end
    return found
  end

  local row = function(entry)
    local record = entry.mapping or {}
    local kind = not entry.mapping and "group" or entry.longer and "both" or "mapping"
    local used = usage(reached(keys, entry, {}))
    return {
      key = entry.key,
      desc = record.desc,
      kind = kind,
      count = entry.longer and #follow(with(keys, entry.key)) or nil,
      owner = record.owner,
      group = used.group,
      uses = used.uses,
    }
  end

  return order.rows(vim.tbl_map(row, entries), row_order)
end

return M
