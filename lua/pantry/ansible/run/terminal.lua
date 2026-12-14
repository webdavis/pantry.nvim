local M = {}

M.start = function(argv, opts)
  local buf = vim.api.nvim_create_buf(false, true)
  local started, job = pcall(vim.api.nvim_buf_call, buf, function()
    return vim.fn.jobstart(argv, {
      term = true,
      cwd = opts.cwd,
      env = opts.env,
      on_exit = function(_, code)
        opts.on_exit(code)
      end,
    })
  end)
  if not started or job <= 0 then
    vim.api.nvim_buf_delete(buf, { force = true })
    return nil, ("could not start %s"):format(argv[1])
  end
  vim.bo[buf].bufhidden = "hide"
  return { buf = buf, job = job, pid = vim.fn.jobpid(job) }
end

-- The run is the leader of its own process group, so a signal to the group also reaches Ansible's workers.
M.interrupt = function(term)
  vim.uv.kill(-term.pid, "sigint")
end

M.stop = function(term)
  pcall(vim.uv.kill, -term.pid, "sigterm")
  vim.fn.jobstop(term.job)
end

M.close = function(term)
  if vim.api.nvim_buf_is_valid(term.buf) then
    vim.api.nvim_buf_delete(term.buf, { force = true })
  end
end

return M
