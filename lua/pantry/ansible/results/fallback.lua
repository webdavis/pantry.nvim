return function(buf, lhs)
  local found = vim.api.nvim_buf_call(buf, function()
    return vim.fn.maparg(lhs, "n", false, true)
  end)
  if next(found) then
    return function()
      if found.callback then
        found.callback()
      else
        vim.api.nvim_feedkeys(vim.keycode(found.rhs), found.noremap == 1 and "n" or "m", false)
      end
    end
  end
  return function()
    if #vim.lsp.get_clients({ bufnr = 0, method = "textDocument/hover" }) > 0 then
      vim.lsp.buf.hover()
    else
      vim.api.nvim_feedkeys(lhs, "n", false)
    end
  end
end
