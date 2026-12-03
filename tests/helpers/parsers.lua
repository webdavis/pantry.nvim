local Helpers = require("tests.helpers")
local n = Helpers.n

local p = {}

p.setup = function(opts, available, installed)
  n.exec_lua(
    [[
    local opts, available, installed = ...
    _G.installs = {}
    _G.available = available
    _G.progress = {}
    vim.api.nvim_create_autocmd("Progress", {
      pattern = "pantry.parsers",
      callback = function(event)
        table.insert(_G.progress, { event.data.id, event.data.text[1], event.data.status })
      end,
    })
    package.loaded["nvim-treesitter"] = {
      install = function(languages)
        table.insert(_G.installs, languages)
        return { await = function() end }
      end,
    }
    package.loaded["nvim-treesitter.config"] = {
      get_installed = function()
        return installed
      end,
      get_available = function()
        return vim.deepcopy(_G.available)
      end,
    }
    require("pantry").setup({ parsers = opts })
  ]],
    opts or {},
    available or {},
    installed or {}
  )
end

p.open = function(filetype, line)
  local buf = n.api.nvim_create_buf(false, true)
  if line then
    n.api.nvim_buf_set_lines(buf, 0, -1, false, { line })
  end
  n.api.nvim_set_option_value("filetype", filetype, { buf = buf })
  return buf
end

p.highlighted = function(buf)
  return n.exec_lua(
    [[
    local buf = ...
    if not vim.api.nvim_buf_is_loaded(buf) then
      return false
    end
    local parser = vim.treesitter.get_parser(buf)
    if not parser then
      return false
    end
    -- A hidden buffer can have a highlighter before its first parse.
    parser:parse()
    return #vim.inspect_pos(buf, 0, 0).treesitter > 0
  ]],
    buf
  )
end

p.installs = function()
  return n.exec_lua("return _G.installs")
end

p.progress = function()
  return n.exec_lua("return _G.progress")
end

p.is_enabled = function()
  return n.exec_lua("return require('pantry.parsers').is_enabled()")
end

p.hold_timers = function()
  n.exec_lua([[
    _G.timers = {}
    vim.defer_fn = function(fn)
      local timer = { fn = fn }
      timer.is_closing = function()
        return timer.closed == true
      end
      timer.close = function()
        timer.closed = true
        for i, pending in ipairs(_G.timers) do
          if pending == timer then
            table.remove(_G.timers, i)
            break
          end
        end
      end
      table.insert(_G.timers, timer)
      return timer
    end
  ]])
end

p.tick = function()
  return n.exec_lua([[
    local timer = _G.timers[1]
    if not timer then
      return false
    end
    timer:close()
    timer.fn()
    return true
  ]])
end

p.unbuild = function(language)
  n.exec_lua(
    [[
    _G.runtimepath = vim.o.runtimepath
    for _, parser in ipairs(vim.api.nvim_get_runtime_file("parser/" .. ... .. ".*", true)) do
      vim.opt.runtimepath:remove(vim.fs.dirname(vim.fs.dirname(parser)))
    end
  ]],
    language
  )
end

p.build = function()
  n.exec_lua("vim.o.runtimepath = _G.runtimepath")
end

return p
