local frame = require("pantry.ansible.frame")

local M = {}

-- Renaming a terminal keeps its term:// name in a new unlisted buffer, which nothing needs.
local rename = function(buf, name)
  local old = vim.api.nvim_buf_get_name(buf)
  frame.name(buf, name)
  for _, other in ipairs(vim.api.nvim_list_bufs()) do
    if other ~= buf and vim.api.nvim_buf_get_name(other) == old and not vim.api.nvim_buf_is_loaded(other) then
      vim.api.nvim_buf_delete(other, { force = true })
    end
  end
end

-- The program starts in a hidden window of the size it will be shown at, since Ansible reads its width once.
M.start = function(argv, opts)
  local buf = vim.api.nvim_create_buf(false, true)
  local win = vim.api.nvim_open_win(buf, false, {
    relative = "editor",
    row = 0,
    col = 0,
    width = opts.size.width,
    height = opts.size.height,
    style = "minimal",
    border = "none",
    hide = true,
    focusable = false,
  })
  local started, job = pcall(vim.api.nvim_win_call, win, function()
    -- The builtin, since a plugin that wraps vim.fn.jobstart would take the run's terminal over.
    return vim.call("jobstart", argv, {
      term = true,
      cwd = opts.cwd,
      env = opts.env,
      on_exit = function(_, code)
        if vim.api.nvim_get_current_buf() == buf and vim.api.nvim_get_mode().mode == "t" then
          vim.cmd.stopinsert()
        end
        opts.on_exit(code)
      end,
    })
  end)
  vim.api.nvim_win_close(win, true)
  if not started or job <= 0 then
    vim.api.nvim_buf_delete(buf, { force = true })
    return nil, ("could not start %s"):format(argv[1])
  end
  vim.bo[buf].bufhidden = "hide"
  rename(buf, opts.name)
  vim.bo[buf].filetype = "pantry-ansible-output"
  vim.api.nvim_buf_attach(buf, false, {
    on_lines = function(_, _, _, first, _, last)
      opts.on_output(vim.api.nvim_buf_get_lines(buf, first, last, false))
    end,
  })
  -- Neovim closes an ended terminal on the next key typed into it, which would lose the run's output.
  vim.api.nvim_create_autocmd("TermEnter", {
    buffer = buf,
    callback = function()
      if vim.fn.jobwait({ job }, 0)[1] ~= -1 then
        vim.schedule(vim.cmd.stopinsert)
      end
    end,
  })
  -- A program that already ended has no process id, and no process left to stop.
  local alive, pid = pcall(vim.fn.jobpid, job)
  return { buf = buf, job = job, pid = alive and pid or nil }
end

local STOP_AFTER = 5000

-- uv puts Ansible in a process group of its own, so each process of the run gets the signal.
local signal = function(term, name)
  local pids = { term.pid }
  local index = 1
  while pids[index] do
    vim.list_extend(pids, vim.api.nvim_get_proc_children(pids[index]))
    index = index + 1
  end
  for _, pid in ipairs(pids) do
    pcall(vim.uv.kill, -pid, name)
    pcall(vim.uv.kill, pid, name)
  end
end

M.stop = function(term)
  signal(term, "sigterm")
  vim.fn.jobstop(term.job)
end

-- Ansible can hang on an interrupt while its workers end, so a run that is still going later is stopped.
M.interrupt = function(term)
  signal(term, "sigint")
  vim.defer_fn(function()
    if vim.fn.jobwait({ term.job }, 0)[1] == -1 then
      M.stop(term)
    end
  end, STOP_AFTER)
end

local SCREEN_ROWS = 200

M.last_line = function(term)
  if not vim.api.nvim_buf_is_valid(term.buf) then
    return ""
  end
  local count = vim.api.nvim_buf_line_count(term.buf)
  local lines = vim.api.nvim_buf_get_lines(term.buf, math.max(0, count - SCREEN_ROWS), count, false)
  for index = #lines, 1, -1 do
    if lines[index]:match("%S") then
      return lines[index]
    end
  end
  return ""
end

M.close = function(term)
  if term and vim.api.nvim_buf_is_valid(term.buf) then
    vim.api.nvim_buf_delete(term.buf, { force = true })
  end
end

return M
