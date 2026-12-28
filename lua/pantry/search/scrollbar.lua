local M = {}

local ns = vim.api.nvim_create_namespace("pantry.search.scrollbar")
local groups = {
  track = "PantrySearchScrollbarTrack",
  thumb = "PantrySearchScrollbarThumb",
  match = "PantrySearchScrollbar",
  current = "PantrySearchScrollbarCurrent",
}

local close = function(strip)
  if vim.api.nvim_win_is_valid(strip.win) then
    vim.api.nvim_win_close(strip.win, true)
  end
end

local paint = function(buf, cells)
  vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, vim.split((" "):rep(#cells), ""))
  for row, cell in ipairs(cells) do
    vim.api.nvim_buf_set_extmark(buf, ns, row - 1, 0, { end_col = 1, hl_group = groups[cell] })
  end
end

-- Lies under every float that opens over a split, and right above the float it belongs to.
local layer_of = function(win)
  local own = vim.api.nvim_win_get_config(win).zindex
  return own and own + 1 or 20
end

local at_the_right_edge = function(win, height)
  return {
    relative = "win",
    win = win,
    anchor = "NE",
    row = 0,
    col = vim.api.nvim_win_get_width(win),
    width = 1,
    height = height,
    focusable = false,
    style = "minimal",
    border = "none",
    zindex = layer_of(win),
  }
end

local scratch = function()
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  return buf
end

M.new = function(window_cache)
  local strips = window_cache(close)
  local scrollbar = {}
  -- A completion lets no window open and no buffer go, so the next try uses the same buffer.
  local unshown

  local strip_of = function(win, height)
    local strip = strips[win]
    if strip and vim.api.nvim_win_is_valid(strip.win) then
      vim.api.nvim_win_set_config(strip.win, at_the_right_edge(win, height))
      return strip
    end
    unshown = unshown and vim.api.nvim_buf_is_valid(unshown) and unshown or scratch()
    local buf = unshown
    local float = vim.api.nvim_open_win(buf, false, at_the_right_edge(win, height))
    unshown = nil
    vim.wo[float].winhighlight = "NormalFloat:Normal"
    -- Without this, `:only` and `:fclose` close the scrollbar.
    if vim.fn.exists("+winpinned") == 1 then
      vim.wo[float].winpinned = true
    end
    strips[win] = { win = float, buf = buf }
    return strips[win]
  end

  scrollbar.show = function(win, cells)
    local drawn = vim.api.nvim_win_get_width(win) .. " " .. table.concat(vim.tbl_map(tostring, cells), " ")
    local old = strips[win]
    if old and old.drawn == drawn and vim.api.nvim_win_is_valid(old.win) then
      return
    end
    local strip = strip_of(win, #cells)
    paint(strip.buf, cells)
    strip.drawn = drawn
  end

  scrollbar.hide = function(win)
    if unshown and vim.api.nvim_buf_is_valid(unshown) then
      vim.api.nvim_buf_delete(unshown, { force = true })
    end
    unshown = nil
    if strips[win] then
      close(strips[win])
      strips[win] = nil
    end
  end

  return scrollbar
end

return M
