return require("pantry.ansible.trust.part").new({
  fs = vim.fs,
  uv = vim.uv,
  confirm = function(question)
    if #vim.api.nvim_list_uis() == 0 or vim.fn.reg_executing() ~= "" then
      return false
    end
    -- Keys typed or queued before the question would answer it, so they are dropped first.
    -- Under :normal the queue then gives Escape for good, so an Escape answers no.
    repeat
      local key = vim.fn.getchar(0)
      if key == 27 then
        return false
      end
    until key == 0
    local asked, answer = pcall(vim.fn.input, { prompt = question .. " [y/N] ", cancelreturn = "" })
    -- The answered question stays on the command line, and a message after it, such as quickfix's, needs Press ENTER.
    vim.cmd.redraw()
    return asked and answer:lower():match("^y") ~= nil
  end,
  display = function(path)
    return vim.fn.fnamemodify(path, ":~")
  end,
  root = function(buf)
    local path = vim.api.nvim_buf_get_name(buf)
    path = path ~= "" and path or vim.fn.getcwd() .. "/"
    return vim.fs.root(path, "ansible.cfg") or vim.fs.dirname(path)
  end,
  notify = function(message, level)
    vim.notify(message, level)
  end,
})
