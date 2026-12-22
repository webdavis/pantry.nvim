local order = require("pantry.keytools.core.menu.order")

local M = {}

local with = function(keys, key)
  local longer = { unpack(keys) }
  longer[#longer + 1] = key
  return longer
end

local UNTYPABLE = { ["<Plug>"] = true, ["<SNR>"] = true }
local USED_KEYS_BEFORE_GROUPING = 3

local settled = function(rows)
  local used = vim.tbl_filter(function(row)
    return (row.uses or 0) > 0
  end, rows)
  return #used >= USED_KEYS_BEFORE_GROUPING and vim.iter(used):any(function(row)
    return row.group == "most"
  end)
end

M.of = function(keys, entries, follow, usage, row_order, parts)
  local function reached(below_keys, entry, found)
    found[#found + 1] = entry.mapping
    local longer = with(below_keys, entry.key)
    for _, below in ipairs(entry.longer and follow(longer) or {}) do
      reached(longer, below, found)
    end
    return found
  end

  local part_of = function(records)
    local only_here = vim.iter(records):all(function(record)
      return record.buffer ~= nil
    end)
    local yours = vim.iter(records):any(function(record)
      return record.label or record.id ~= nil and not record.from_neovim and record.owner ~= "neovim"
    end)
    return only_here and "file" or yours and "yours" or "neovim"
  end

  local row = function(entry)
    local record = entry.mapping or {}
    local kind = not entry.mapping and "group" or entry.longer and "both" or "mapping"
    local below = reached(keys, entry, {})
    local used = usage(below)
    return {
      key = entry.key,
      desc = record.desc,
      kind = kind,
      count = entry.longer and #follow(with(keys, entry.key)) or nil,
      owner = record.owner,
      group = used.group,
      uses = used.uses,
      part = parts and part_of(below) or nil,
    }
  end

  local typable = vim.tbl_filter(function(entry)
    return #keys > 0 or not UNTYPABLE[entry.key]
  end, entries)
  local rows = vim.tbl_map(row, typable)
  if not settled(rows) then
    for _, shown in ipairs(rows) do
      shown.group = nil
    end
  end
  return order.rows(rows, row_order)
end

return M
