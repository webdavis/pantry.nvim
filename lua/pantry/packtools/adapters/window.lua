local view = require("pantry.packtools.core.plugins_view")
local window_views = require("pantry.packtools.adapters.window_views")

local M = {}

local groups = { text = "NormalFloat", faint = "NonText", grey = "Comment", ok = "DiagnosticOk" }
groups.err, groups.info, groups.rule = "DiagnosticError", "DiagnosticInfo", "FloatBorder"
groups.warn = "DiagnosticWarn"
local ns = vim.api.nvim_create_namespace("packtools-window")

local paint = function(buf, lines)
  vim.bo[buf].modifiable = true
  vim.api.nvim_buf_set_lines(
    buf,
    0,
    -1,
    false,
    vim.tbl_map(function(l)
      return l.text
    end, lines)
  )
  vim.bo[buf].modifiable = false
  vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  for i, line in ipairs(lines) do
    for _, mark in ipairs(line.marks) do
      if mark[1] < #line.text then
        local stop = math.min(mark[2], #line.text)
        vim.api.nvim_buf_set_extmark(buf, ns, i - 1, mark[1], { end_col = stop, hl_group = mark[3] })
      end
    end
  end
end

local line_of = function(row, width)
  if row.section then
    local title = "── " .. row.section .. " ──"
    return { text = title, marks = { { 0, #title, row.alpha < 0.5 and "Comment" or "Title" } } }
  end
  local text, marks = "", {}
  for _, chunk in ipairs(row.chunks) do
    local hl = (chunk[3] or 1) < 0.5 and "Comment" or groups[chunk[2]]
    marks[#marks + 1] = { #text, #text + #chunk[1], hl }
    text = text .. chunk[1]
  end
  return { text = text:sub(1, width), marks = marks }
end

local centred = function(items, width)
  local out = {}
  for _, text in ipairs(view.legend_lines(items, width - 2)) do
    local left = math.max(0, math.floor((width - #text) / 2))
    local marks, from = {}, 1
    for _, item in ipairs(items) do
      local at = text:find(item[1] .. " " .. item[2], from, true)
      if at then
        marks[#marks + 1], from = { left + at - 1, left + at - 1 + #item[1], "FloatBorder" }, at + 1
      end
    end
    out[#out + 1] = { text = (" "):rep(left) .. text, marks = marks }
  end
  return out
end

local float = function(buf, config, enter)
  return vim.api.nvim_open_win(buf, enter, vim.tbl_extend("force", { relative = "editor", style = "minimal" }, config))
end

M.open = function(actions, keys)
  local W, H = math.floor(vim.o.columns * 0.8), math.floor((vim.o.lines - vim.o.cmdheight) * 0.8)
  local inner, top, left = W - 2, math.floor((vim.o.lines - H - 2) / 2), math.floor((vim.o.columns - W - 2) / 2)
  local frame_buf, body_buf = vim.api.nvim_create_buf(false, true), vim.api.nvim_create_buf(false, true)
  vim.bo[frame_buf].bufhidden, vim.bo[body_buf].bufhidden = "wipe", "wipe"
  local frame =
    float(frame_buf, { row = top, col = left, width = W, height = H, border = "rounded", focusable = false })
  local body = float(body_buf, { row = top + 3, col = left + 2, width = inner, height = H - 4, zindex = 51 }, true)
  vim.wo[body].cursorline, vim.wo[body].wrap, vim.wo[frame].wrap = true, false, false
  local views = window_views(actions)
  local state = { view = 1, rows = {}, body = body, skipped = {} }
  local rule = function()
    local text = " " .. ("─"):rep(inner)
    return { text = text, marks = { { 1, #text, "FloatBorder" } } }
  end

  state.name = function()
    return views[state.view].name
  end
  state.render = function()
    if not vim.api.nvim_win_is_valid(body) then
      return
    end
    local rows, header, legend = views[state.view].show(state)
    vim.api.nvim_win_set_config(
      frame,
      { title = { { " " .. state.name():upper() .. " ", "Title" } }, title_pos = "right" }
    )
    local keys = centred(legend, W)
    local lines = { { text = " " .. header, marks = {} }, rule() }
    vim.api.nvim_win_set_config(body, { height = H - 3 - #keys })
    for _ = 1, H - 3 - #keys do
      lines[#lines + 1] = { text = "", marks = {} }
    end
    lines[#lines + 1] = rule()
    vim.list_extend(lines, keys)
    paint(frame_buf, lines)
    state.rows = rows
    paint(
      body_buf,
      vim.tbl_map(function(row)
        return line_of(row, inner)
      end, state.rows)
    )
  end

  state.plugin = function()
    return state.rows[vim.api.nvim_win_get_cursor(body)[1]]
  end
  state.close = function()
    pcall(vim.api.nvim_win_close, body, true)
    pcall(vim.api.nvim_win_close, frame, true)
  end
  state.cycle = function(by)
    state.view = (state.view - 1 + by) % #views + 1
    if views[state.view].enter then
      views[state.view].enter(state)
    end
    state.render()
  end
  vim.api.nvim_create_autocmd("WinClosed", { pattern = tostring(body), once = true, callback = state.close })
  state.render()
  keys(state, body_buf)
  return state
end

return M
