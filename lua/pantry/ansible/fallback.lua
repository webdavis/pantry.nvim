return function(buf, lhs, notify)
  local previous = vim.api.nvim_buf_call(buf, function()
    return vim.fn.maparg(lhs, "n", false, true)
  end)
  return function()
    if previous.callback then
      previous.callback()
    elseif previous.rhs then
      vim.api.nvim_feedkeys(vim.keycode(previous.rhs), previous.noremap == 1 and "n" or "m", false)
    elseif lhs == "K" and #vim.lsp.get_clients({ bufnr = buf, method = "textDocument/hover" }) > 0 then
      vim.lsp.buf.hover()
    else
      local ran, problem = pcall(vim.cmd.normal, { (vim.v.count > 0 and vim.v.count or "") .. lhs, bang = true })
      if not ran then
        notify((problem:gsub("^Vim:", "")))
      end
    end
  end
end
