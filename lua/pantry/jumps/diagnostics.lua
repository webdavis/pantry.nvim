local targets = require("pantry.jumps.core.diagnostics")

local M = {}

local clamp_row = function(row, line_count)
  return math.max(0, math.min(row, line_count - 1))
end

local logical_position = function(diagnostic, entry)
  if entry._extmark_id then
    local namespace = diagnostic.get_namespace(entry.namespace).user_data.location_ns
    local mark = vim.api.nvim_buf_get_extmark_by_id(entry.bufnr, namespace, entry._extmark_id, { details = true })
    if mark[3] then
      if not mark[3].invalid then
        return mark[1], mark[2]
      end
      return
    end
  end
  return entry.lnum, entry.col
end

local positions = function(diagnostic, buf, opts, line_count, resume_from_source)
  local found, last_columns = {}, {}
  for _, entry in ipairs(diagnostic.get(buf, opts)) do
    entry.lnum = clamp_row(entry.lnum, line_count)
    entry.end_lnum = clamp_row(entry.end_lnum, line_count)
    entry.col = math.max(0, entry.col)
    entry.end_col = math.max(0, entry.end_col)
    local row, col = logical_position(diagnostic, entry)
    if row and row < line_count then
      local last_col = last_columns[row]
      if not last_col then
        local line = vim.api.nvim_buf_get_lines(buf, row, row + 1, true)[1]
        last_col = math.max(#line - 1, 0)
        last_columns[row] = last_col
      end
      found[#found + 1] = {
        row = row + 1,
        col = col,
        last_col = last_col,
        diagnostic = entry,
        resume_row = resume_from_source and entry.lnum + 1 or nil,
        resume_col = resume_from_source and entry.col or nil,
      }
    end
  end
  return found
end

M.new = function(diagnostic, resume_from_source)
  local mover = function(severity)
    return function(direction, count)
      local opts = diagnostic.config().jump or {}
      if opts.diagnostic then
        return diagnostic.jump({ diagnostic = opts.diagnostic })
      end
      if opts.cursor_position then
        vim.deprecate("opts.cursor_position", "opts.pos", "0.13")
      end
      local win = opts.win_id or opts.winid or vim.api.nvim_get_current_win()
      local buf = vim.api.nvim_win_get_buf(win)
      local from = opts.cursor_position or opts.pos or vim.api.nvim_win_get_cursor(win)
      local line_count = vim.api.nvim_buf_line_count(buf)
      local filter = vim.tbl_extend("force", opts, { severity = severity })
      local found = positions(diagnostic, buf, filter, line_count, resume_from_source)
      local target = targets.target(found, from, direction, count, line_count, opts.wrap ~= false)
      if target then
        return diagnostic.jump({ diagnostic = target.diagnostic })
      end
      if opts.win_id then
        vim.deprecate("opts.win_id", "opts.winid", "0.13")
      end
      vim.api.nvim_echo({ { "No more valid diagnostics to move to", "WarningMsg" } }, true, {})
    end
  end

  return { errors = mover(diagnostic.severity.ERROR), warnings = mover(diagnostic.severity.WARN) }
end

return M
