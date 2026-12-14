local here = require("pantry.search.scope.here")
local syntax = require("pantry.search.scope.syntax")

local M = {}

local ns = vim.api.nvim_create_namespace("pantry.search.scope")

M.new = function(marks, applied, start)
  local scope = {}
  local kind = "all"

  ---@param setting? "all"|"code"|"comments"|"strings"
  scope.syntax = function(setting)
    vim.validate("kind", setting, function(value)
      return syntax.after(value) ~= nil
    end, true, "one of all, code, comments, strings")
    kind = setting or syntax.after(kind)
    return kind
  end

  scope.clear = function()
    kind = "all"
    for buf, mark in pairs(marks) do
      if vim.api.nvim_buf_is_valid(buf) then
        vim.api.nvim_buf_del_extmark(buf, ns, mark)
      end
      marks[buf] = nil
    end
  end

  scope.here = function(buf, cursor)
    if marks[buf] then
      vim.api.nvim_buf_del_extmark(buf, ns, marks[buf])
      marks[buf] = nil
      return nil
    end
    local block = here.around(buf, cursor)
    if block then
      marks[buf] = vim.api.nvim_buf_set_extmark(buf, ns, block[1], block[2], { end_row = block[3], end_col = block[4] })
    end
    return block
  end

  local block_of = function(buf)
    local mark = marks[buf] and vim.api.nvim_buf_get_extmark_by_id(buf, ns, marks[buf], { details = true })
    if mark and mark[1] then
      return { mark[1], mark[2], mark[3].end_row, mark[3].end_col }
    end
    marks[buf] = nil
  end

  scope.label = function(buf)
    local names = {}
    if kind ~= "all" then
      table.insert(names, kind)
    end
    if block_of(buf) then
      table.insert(names, "in block")
    end
    return names[1] and table.concat(names, " ")
  end

  local redraw = function()
    vim.api.nvim__redraw({ valid = false })
  end

  scope.ready = function(buf, on_ready)
    return kind == "all" or syntax.ready(buf, on_ready or redraw)
  end

  scope.allows = function(buf, match)
    local block = block_of(buf)
    if block and #here.inside({ match }, block) == 0 then
      return false
    end
    return syntax.is(buf, match, kind)
  end

  scope.apply = function(buf, matches, whole)
    if not scope.ready(buf) then
      return { scanned = 0, skipped = matches.skipped }
    end
    local block = block_of(buf)
    local key = kind .. " " .. table.concat(block or {}, " ")
    local cached = applied[buf]
    local highlighter = kind ~= "all" and vim.treesitter.highlighter.active[buf]
    if
      not cached
      or cached.matches ~= matches
      or cached.key ~= key
      or cached.highlighter ~= highlighter
      or (whole and cached.kept.scanned)
    then
      local within = block and here.inside(matches, block) or matches
      local kept = syntax.keep(buf, within, kind, not whole and start() or nil)
      kept.scanned = kept.scanned or matches.scanned
      kept.skipped = matches.skipped
      cached = { matches = matches, key = key, highlighter = highlighter, kept = kept }
      applied[buf] = cached
    end
    return cached.kept
  end

  return scope
end

return M
