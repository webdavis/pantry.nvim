local FoldOwnership = require("pantry.parsers.fold_ownership")

local M = {}

local indent = "v:lua.require'nvim-treesitter'.indentexpr()"
local foldexpr = "v:lua.vim.treesitter.foldexpr()"

local set = function(options, previous, key, value)
  local current = options[key]
  if current ~= value then
    previous[key] = current
    options[key] = value
  end
end

local restore = function(options, previous, key, value)
  if previous[key] ~= nil and options[key] == value then
    options[key] = previous[key]
  end
end

local change_fold = function(options, previous, key, applied, leaving)
  local saved = previous[key]
  if saved == nil then
    return
  end
  local value
  value, previous[key] = FoldOwnership.transition(saved, options[key], applied, leaving)
  if value ~= nil then
    options[key] = value
  end
end

M.new = function(treesitter, config)
  local attached = {}
  local editor = {}
  local active = treesitter.highlighter.active

  local stop = function(buf, highlight)
    local options = vim.bo[buf]
    local syntax = options.syntax
    local spell = options.spelloptions
    if syntax == highlight.syntax then
      syntax = highlight.previous_syntax
    end
    if spell == highlight.spell then
      spell = highlight.previous_spell
    end
    treesitter.stop(buf)
    if options.syntax ~= syntax then
      options.syntax = syntax
    end
    if options.spelloptions ~= spell then
      options.spelloptions = spell
    end
  end

  editor.transition = function(buf, win, leaving)
    local state = attached[buf]
    local previous = state and state.windows[win]
    if previous and (previous.parked == true) ~= leaving then
      local options = vim.wo[win][0]
      change_fold(options, previous, "foldmethod", "expr", leaving)
      change_fold(options, previous, "foldexpr", foldexpr, leaving)
      previous.parked = leaving
    end
  end

  editor.inherit = function(buf, source, target)
    local state = attached[buf]
    local previous = state and state.windows[source]
    if previous then
      local options = vim.wo[source][0]
      local method = previous.foldmethod
        and FoldOwnership.inherit(previous.foldmethod, options.foldmethod, "expr", previous.parked)
      local expr = previous.foldexpr
        and FoldOwnership.inherit(previous.foldexpr, options.foldexpr, foldexpr, previous.parked)
      if method or expr then
        state.windows[target] = { foldmethod = method, foldexpr = expr }
      end
    end
  end

  editor.start = function(buf, language)
    local state = attached[buf] or { windows = {} }
    local highlight = state.highlight
    local options = vim.bo[buf]
    if highlight and active[buf] == highlight.owner and highlight.language ~= language then
      stop(buf, highlight)
      state.highlight = nil
    end
    if not config.highlight then
      if not config.is_built(language) then
        return false
      end
    elseif not active[buf] then
      local syntax, spell = options.syntax, options.spelloptions
      if not pcall(treesitter.start, buf, language) then
        return false
      end
      state.highlight = {
        owner = active[buf],
        language = language,
        previous_syntax = syntax,
        previous_spell = spell,
        syntax = options.syntax,
        spell = options.spelloptions,
      }
    end
    attached[buf] = state
    if config.indent then
      set(options, state, "indentexpr", indent)
    end
    if config.folds then
      for _, win in ipairs(vim.fn.win_findbuf(buf)) do
        local previous = state.windows[win] or {}
        state.windows[win] = previous
        previous.parked = false
        local window = vim.wo[win][0]
        set(window, previous, "foldexpr", foldexpr)
        set(window, previous, "foldmethod", "expr")
      end
    end
    return true
  end

  editor.detach = function(buf)
    local state = attached[buf]
    if not state then
      return
    end
    for _, win in ipairs(vim.fn.win_findbuf(buf)) do
      editor.transition(buf, win, true)
    end
    attached[buf] = nil
    if not vim.api.nvim_buf_is_loaded(buf) then
      return
    end
    local highlight = state.highlight
    if highlight and active[buf] == highlight.owner then
      stop(buf, highlight)
    end
    restore(vim.bo[buf], state, "indentexpr", indent)
  end

  editor.close = function()
    for buf in pairs(attached) do
      editor.detach(buf)
    end
  end

  return editor
end

return M
