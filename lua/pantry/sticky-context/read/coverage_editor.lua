local Coverage = require("pantry.sticky-context.read.coverage")
local Fs = require("pantry.sticky-context.read.coverage_fs")
local Idle = require("pantry.sticky-context.read.idle")
local Lua = require("pantry.sticky-context.read.coverage_lua")
local Report = require("pantry.sticky-context.read.coverage_report")

local M = {}

M.new = function(deps)
  local editor = deps.editor
  local reader, idle
  local open = true
  local defer = function(callback, delay)
    local timer = editor.defer_fn(callback, delay)
    return function()
      if not timer:is_closing() then
        timer:close()
      end
    end
  end
  local files = Fs.new({
    uv = editor.uv,
    fs = editor.fs,
    defer = defer,
    schedule = editor.schedule_wrap,
    changed = function()
      if open then
        reader.invalidate()
        idle.clear()
        deps.refresh_visible()
      end
    end,
  })
  reader = Coverage.new({
    find = files.find,
    read = files.read,
    lookup = Report.new({
      read = files.read,
      normalize = editor.fs.normalize,
      dirname = editor.fs.dirname,
      decode = editor.json.decode,
    }),
    diff = function(base, current)
      return editor.text.diff(base, current, { result_type = "indices" })
    end,
    buffer = function(request)
      local buf = request.buf
      if editor.api.nvim_buf_is_loaded(buf) and editor.api.nvim_buf_get_changedtick(buf) == request.tick then
        return table.concat(editor.api.nvim_buf_get_lines(buf, 0, -1, false), "\n") .. "\n"
      end
    end,
    lua_unmeasured = Lua.new({
      root = function(text)
        return editor.treesitter.get_string_parser(text, "lua"):parse()[1]:root()
      end,
    }),
  })
  idle = Idle.new({ defer = defer, read = reader.read, changed = deps.refresh })

  return {
    get = function(win, buf, file, subject, cursor, columns)
      if subject.kind ~= "function" or type(file) ~= "string" or editor.bo[buf].buftype ~= "" then
        idle.forget(win)
        return nil
      end
      local tick = editor.api.nvim_buf_get_changedtick(buf)
      local key = table.concat({ buf, file, tick, subject.line, subject.last }, ":")
      return idle.get(win, key, {
        file = file,
        buf = buf,
        line = subject.line,
        last = subject.last,
        language = editor.bo[buf].filetype,
        columns = columns,
        tick = tick,
      }, cursor[1] .. ":" .. cursor[2])
    end,
    forget = idle.forget,
    close = function()
      open = false
      idle.clear()
      reader.invalidate()
      files.close()
    end,
  }
end

return M
