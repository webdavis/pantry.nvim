local view = require("pantry.search.view")

local M = {}

local name_of = function(buf)
  local name = vim.api.nvim_buf_get_name(buf)
  return name == "" and "[No Name]" or vim.fn.fnamemodify(name, ":~:.")
end

M.groups = function(pattern, bufs)
  local groups = {}
  for _, buf in ipairs(bufs) do
    vim.fn.bufload(buf)
    local found = view.found(buf, pattern)
    if #found > 0 then
      local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
      table.insert(groups, { buf = buf, name = name_of(buf), lines = lines, matches = found })
    end
  end
  return groups
end

M.listed = function()
  return vim.tbl_map(function(info)
    return info.bufnr
  end, vim.fn.getbufinfo({ buflisted = 1 }))
end

return M
