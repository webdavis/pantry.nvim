local disk = require("pantry.disk")
local native = require("pantry.autoreload.native")

local M = {}

---@param loop? { new_watcher: function, schedule: function, native: fun(buf: integer): boolean }
M.new = function(loop)
  loop = vim.tbl_extend("keep", loop or {}, {
    new_watcher = vim.uv.new_fs_event,
    schedule = vim.schedule,
    native = native.watches,
  })
  disk.watch("autoreload")
  local handles = {}
  local folders = {}
  local lost = {}

  local unwatch = function(buf)
    lost[buf] = nil
    if not handles[buf] then
      return
    end
    handles[buf]:stop()
    handles[buf]:close()
    handles[buf], folders[buf] = nil, nil
  end

  local watch = function(buf)
    local name = vim.api.nvim_buf_get_name(buf)
    if name == "" or vim.bo[buf].buftype ~= "" then
      return
    end
    local folder = vim.fs.dirname(name)
    if folders[buf] == folder then
      return
    end
    unwatch(buf)
    local awaited = disk.state(buf) == "new"
    local handle = loop.new_watcher()
    local started = handle:start(folder, {}, function()
      loop.schedule(function()
        if handles[buf] ~= handle or not vim.api.nvim_buf_is_loaded(buf) or disk.state(buf) ~= "changed" then
          return
        end
        if awaited and not vim.bo[buf].modified then
          -- Neovim only warns about a file created after its buffer, so read it afresh.
          vim.api.nvim_buf_call(buf, vim.cmd.edit)
          awaited = false
        elseif awaited or lost[buf] or not loop.native(buf) then
          vim.cmd.checktime(buf)
          lost[buf] = nil
        end
      end)
    end)
    if started then
      handles[buf], folders[buf] = handle, folder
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
