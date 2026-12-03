local buffers = require("pantry.autoreload.buffers")
local native = require("pantry.autoreload.native")
local rules = require("pantry.autoreload.rules")

local M = {}

M.new = function(disk, loop)
  loop = vim.tbl_extend("keep", loop or {}, {
    new_watcher = vim.uv.new_fs_event,
    schedule = vim.schedule,
    native = native.watches,
    autoread = native.autoread,
    path = buffers.file_path,
    loaded = vim.api.nvim_buf_is_loaded,
    modified = function(buf)
      return vim.bo[buf].modified
    end,
    edit = function(buf)
      vim.api.nvim_buf_call(buf, vim.cmd.edit)
    end,
    checktime = vim.cmd.checktime,
  })
  disk.watch("autoreload")
  local handles = {}
  local folders = {}
  local awaited = {}
  local lost = {}

  local unwatch = function(buf)
    awaited[buf] = nil
    lost[buf] = nil
    if not handles[buf] then
      return
    end
    handles[buf]:stop()
    handles[buf]:close()
    handles[buf], folders[buf] = nil, nil
  end

  local watch = function(buf, has_baseline)
    local name = loop.path(buf)
    if not name then
      return
    end
    local folder = vim.fs.dirname(name)
    if folders[buf] == folder then
      if has_baseline then
        awaited[buf] = nil
      end
      return
    end
    unwatch(buf)
    local missing = not has_baseline and disk.state(buf) == "new"
    local handle = loop.new_watcher()
    local started = handle:start(folder, {}, function()
      loop.schedule(function()
        if handles[buf] ~= handle or not loop.loaded(buf) or disk.state(buf) ~= "changed" then
          return
        end
        local waiting_for_file = awaited[buf]
        local action = rules.action(
          waiting_for_file,
          waiting_for_file and loop.modified(buf),
          waiting_for_file and loop.autoread(buf),
          lost[buf],
          loop.native(buf)
        )
        if action == "edit" then
          -- Neovim only warns about a file created after its buffer.
          loop.edit(buf)
          awaited[buf] = nil
        elseif action == "checktime" then
          loop.checktime(buf)
          lost[buf] = nil
        end
      end)
    end)
    if started then
      handles[buf], folders[buf] = handle, folder
      awaited[buf] = missing or nil
    else
      handle:close()
    end
  end

  local gone = function(buf)
    lost[buf] = true
  end

  local close = function()
    for buf in pairs(handles) do
      unwatch(buf)
    end
    disk.unwatch("autoreload")
  end

  return { watch = watch, unwatch = unwatch, gone = gone, close = close }
end

return M
