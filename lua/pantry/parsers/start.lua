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

M.new = function(treesitter)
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

  editor.start = function(buf, language)
    local state = attached[buf] or { windows = {} }
    local highlight = state.highlight
    local options = vim.bo[buf]
    if highlight and active[buf] == highlight.owner and highlight.language ~= language then
      stop(buf, highlight)
      state.highlight = nil
    end
    if not active[buf] then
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
    set(options, state, "indentexpr", indent)
    for _, win in ipairs(vim.fn.win_findbuf(buf)) do
      local previous = state.windows[win] or {}
      state.windows[win] = previous
      local window = vim.wo[win][0]
      set(window, previous, "foldexpr", foldexpr)
      set(window, previous, "foldmethod", "expr")
    end
    return true
  end

  editor.detach = function(buf)
    local state = attached[buf]
    if not state then
      return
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
    for _, win in ipairs(vim.fn.win_findbuf(buf)) do
      local previous = state.windows[win]
      if previous then
        local options = vim.wo[win][0]
        restore(options, previous, "foldmethod", "expr")
        restore(options, previous, "foldexpr", foldexpr)
      end
    end
  end

  editor.close = function()
    for buf in pairs(attached) do
      editor.detach(buf)
    end
  end

  return editor
end

return M
