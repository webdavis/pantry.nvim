local Attach = require("pantry.parsers.attach")
local Progress = require("pantry.parsers.progress")
local Queue = require("pantry.parsers.queue")
local new_batch = require("pantry.parsers.batch")
local Start = require("pantry.parsers.start")
local strings = require("pantry.validate").strings

local M = {}

local stop_previous

local is_built = function(language)
  local ok, loaded = pcall(vim.treesitter.language.add, language)
  return ok and loaded
end

local defer = require("pantry.defer")(vim.defer_fn)

local known = { "ensure_installed", "skip", "progress", "highlight", "indent", "folds", "enabled" }

local validate = function(opts)
  for name in pairs(opts) do
    vim.validate("pantry.parsers." .. tostring(name), name, function(value)
      return vim.list_contains(known, value)
    end, "a known option")
  end
  vim.validate("pantry.parsers.ensure_installed", opts.ensure_installed, strings, true, "a list of language names")
  vim.validate("pantry.parsers.skip", opts.skip, strings, true, "a list of filetypes")
  vim.validate("pantry.parsers.progress", opts.progress, "boolean", true)
  vim.validate("pantry.parsers.highlight", opts.highlight, "boolean", true)
  vim.validate("pantry.parsers.indent", opts.indent, "boolean", true)
  vim.validate("pantry.parsers.folds", opts.folds, "boolean", true)
end

M.setup = function(opts)
  vim.validate("pantry.parsers", opts, "table", true)
  opts = opts or {}
  validate(opts)
  M.disable()
  local found, config = pcall(require, "nvim-treesitter.config")
  if not found then
    vim.notify("pantry.parsers needs the main branch of nvim-treesitter", vim.log.levels.ERROR)
    return
  end
  local treesitter = require("nvim-treesitter")
  local progress = Progress.new({ echo = vim.api.nvim_echo, enabled = opts.progress })
  local batch
  if opts.ensure_installed then
    batch = new_batch(opts.ensure_installed, {
      install = function(languages, on_done)
        treesitter.install(languages):await(on_done)
      end,
      installed = config.get_installed,
      defer = defer,
      progress = progress,
    })
  end
  local editor = Start.new(vim.treesitter, {
    highlight = opts.highlight ~= false,
    indent = opts.indent ~= false,
    folds = opts.folds,
    is_built = is_built,
  })
  local queue = Queue.new({
    install = function(language)
      treesitter.install({ language })
    end,
    is_built = is_built,
    start = editor.start,
    defer = defer,
    progress = progress,
  })
  local attach = Attach.new({
    skip = opts.skip,
    language_for = vim.treesitter.language.get_lang,
    start = editor.start,
    available = config.get_available,
    queue = queue,
  })
  local group = vim.api.nvim_create_augroup("pantry.parsers", {})
  vim.api.nvim_create_autocmd("FileType", {
    group = group,
    callback = function(event)
      queue.forget(event.buf)
      attach(event.buf, event.match)
    end,
  })
  vim.api.nvim_create_autocmd("BufUnload", {
    group = group,
    callback = function(event)
      queue.forget(event.buf)
      editor.detach(event.buf)
    end,
  })
  vim.api.nvim_create_autocmd({ "BufLeave", "BufWinEnter", "WinLeave" }, {
    group = group,
    callback = function(event)
      editor.transition(event.buf, vim.api.nvim_get_current_win(), event.event == "BufLeave")
    end,
  })
  vim.api.nvim_create_autocmd("WinClosed", {
    group = group,
    callback = function(event)
      local win = tonumber(event.match)
      editor.transition(vim.api.nvim_win_get_buf(win), win, true)
    end,
  })
  local split_source
  vim.api.nvim_create_autocmd("WinNewPre", {
    group = group,
    callback = function()
      split_source = vim.api.nvim_get_current_win()
    end,
  })
  vim.api.nvim_create_autocmd("WinNew", {
    group = group,
    callback = function(event)
      local source = split_source
      split_source = nil
      if source then
        editor.inherit(event.buf, source, vim.api.nvim_get_current_win())
      end
    end,
  })
  local tab_source
  vim.api.nvim_create_autocmd({ "TabLeave", "TabNew", "TabEnter" }, {
    group = group,
    callback = function(event)
      local win = vim.api.nvim_get_current_win()
      if event.event == "TabLeave" then
        tab_source = win
      elseif event.event == "TabEnter" then
        tab_source = nil
      elseif tab_source and vim.api.nvim_win_get_buf(tab_source) == event.buf then
        editor.inherit(event.buf, tab_source, win)
      end
    end,
  })
  stop_previous = function()
    vim.api.nvim_del_augroup_by_id(group)
    if batch then
      batch.stop()
    end
    queue.close()
    editor.close()
  end
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    local filetype = vim.bo[buf].filetype
    if vim.api.nvim_buf_is_loaded(buf) and filetype ~= "" then
      attach(buf, filetype)
    end
  end
  if batch then
    batch.start()
  end
end

M.disable = function()
  local stop = stop_previous
  stop_previous = nil
  if stop then
    stop()
  end
end

M.is_enabled = function()
  return stop_previous ~= nil
end

return M
