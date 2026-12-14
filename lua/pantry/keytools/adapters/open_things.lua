local M = {}

local file_name = function(buffer)
  local name = vim.api.nvim_buf_get_name(buffer)
  return name ~= "" and vim.fn.fnamemodify(name, ":t") or "[No Name]"
end

M.buffers = function()
  return vim.tbl_map(function(buffer)
    return { number = buffer.bufnr, name = file_name(buffer.bufnr), modified = buffer.changed == 1 }
  end, vim.fn.getbufinfo({ buflisted = 1 }))
end

M.windows = function()
  return vim.tbl_map(function(window)
    return { number = vim.api.nvim_win_get_number(window), name = file_name(vim.api.nvim_win_get_buf(window)) }
  end, vim.api.nvim_tabpage_list_wins(0))
end

return M
