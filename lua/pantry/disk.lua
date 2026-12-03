local M = {}

local group = "pantry.disk"

local stamp = function(path)
  local stat = vim.uv.fs_stat(path)
  return stat and ("%d.%d"):format(stat.mtime.sec, stat.mtime.nsec)
end

local remember = function(buf)
  if not vim.b[buf].pantry_disk_for_manual_save then
    vim.b[buf].pantry_disk = stamp(vim.api.nvim_buf_get_name(buf))
  end
end

local manual_baseline = function(event)
  local path = vim.api.nvim_buf_get_name(event.buf)
  if event.match ~= path then
    local target = vim.uv.fs_realpath(event.match)
    if not target or target ~= vim.uv.fs_realpath(path) then
      return
    end
  end
  local buffer = vim.b[event.buf]
  buffer.pantry_disk = stamp(path)
  buffer.pantry_disk_for_manual_save = path
end

local keep_for_manual_save = function(buf)
  vim.b[buf].pantry_disk_for_manual_save = vim.api.nvim_buf_get_name(buf)
  vim.api.nvim_create_autocmd({ "BufReadPost", "BufWritePost" }, {
    buffer = buf,
    callback = manual_baseline,
  })
end

local watchers = {}

-- Neovim keeps the time it last read or wrote a file to itself, so pantry keeps its own.
M.watch = function(watcher)
  local already_watching = next(watchers) ~= nil
  watchers[watcher] = true
  if already_watching then
    return
  end
  vim.api.nvim_create_autocmd({ "BufReadPost", "BufWritePost", "BufFilePost" }, {
    group = vim.api.nvim_create_augroup(group, {}),
    callback = function(event)
      remember(event.buf)
    end,
  })
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(buf) then
      remember(buf)
    end
  end
end

M.unwatch = function(watcher)
  if not watchers[watcher] then
    return
  end
  watchers[watcher] = nil
  local stopped = next(watchers) == nil
  if stopped then
    vim.api.nvim_create_augroup(group, {})
  end
  local manual_saves = watcher == "savetools"
  if stopped or manual_saves then
    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
      local buffer = vim.b[buf]
      if not buffer.pantry_disk_for_manual_save then
        if manual_saves and buffer.pantry_disk then
          keep_for_manual_save(buf)
        elseif stopped then
          buffer.pantry_disk = nil
        end
      end
    end
  end
end

---@return "same"|"changed"|"gone"|"new"
M.state = function(buf)
  local path = vim.api.nvim_buf_get_name(buf)
  local now = stamp(path)
  local buffer = vim.b[buf]
  local manual_path = buffer.pantry_disk_for_manual_save
  local seen = (not manual_path or manual_path == path) and buffer.pantry_disk
  if not now then
    return seen and "gone" or "new"
  end
  return seen == now and "same" or "changed"
end

M.writable = function(buf)
  return not vim.bo[buf].readonly and vim.fn.filewritable(vim.api.nvim_buf_get_name(buf)) == 1
end

return M
