local M = {}

local UNTYPABLE = { ["<Plug>"] = true, ["<SNR>"] = true }

M.rows = function(follow)
  local rows = {}
  local function walk(keys)
    for _, entry in
      ipairs(#keys > 0 and follow(keys) or vim.tbl_filter(function(entry)
        return not UNTYPABLE[entry.key]
      end, follow(keys)))
    do
      local longer = { unpack(keys) }
      longer[#longer + 1] = entry.key
      if entry.mapping then
        rows[#rows + 1] = {
          key = table.concat(longer),
          folded = longer,
          desc = entry.mapping.desc,
          kind = "mapping",
          mapping = entry.mapping,
        }
      end
      if entry.longer then
        walk(longer)
      end
    end
  end
  walk({})
  return rows
end

return M
