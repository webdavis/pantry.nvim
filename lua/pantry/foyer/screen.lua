local current = require("pantry.foyer.current")
local git = require("pantry.foyer.git")
local layout = require("pantry.foyer.layout")
local model = require("pantry.foyer.model")
local source = require("pantry.foyer.source")

local M = {}

local map = function(buf, key, run)
  vim.keymap.set("n", key, run, { buffer = buf, nowait = true })
end

local namespace = vim.api.nvim_create_namespace("pantry.foyer")

local BARE =
  { number = false, relativenumber = false, signcolumn = "no", foldcolumn = "0", list = false, cursorline = false }

M.close = function()
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.b[buf].pantry_foyer then
      vim.api.nvim_buf_delete(buf, { force = true })
    end
  end
end

M.show = function(config, tools)
  if vim.b.pantry_foyer then
    return
  end
  local before = vim.api.nvim_get_current_buf()
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  vim.b[buf].pantry_foyer = true
  vim.api.nvim_set_current_buf(buf)
  local win = vim.api.nvim_get_current_win()
  for name, value in pairs(BARE) do
    vim.wo[win][0][name] = value
  end
  map(buf, "q", function()
    if vim.api.nvim_buf_is_valid(before) then
      vim.api.nvim_set_current_buf(before)
    else
      vim.cmd.enew()
    end
  end)
  local facts = {
    root = tools.root(),
    recent = tools.recent(),
    exists = tools.exists,
    realpath = tools.realpath,
    mtime = tools.mtime,
    now = tools.now(),
  }
  local open_task = config.tasks and config.tasks.open or function(item, root)
    source.open(item, root, tools)
  end
  local open = function(row)
    if row.item then
      open_task(row.item, facts.root)
    else
      tools.open(row.path)
    end
  end

  local state = { rows = {}, index = 1 }
  current.follow(buf, state)
  local draw = function()
    local built = model.build(config, facts)
    local shown_in = vim.fn.win_findbuf(buf)[1]
    local window = { width = vim.api.nvim_win_get_width(shown_in), height = vim.api.nvim_win_get_height(shown_in) }
    local drawn = layout.draw(built, config, window)
    vim.bo[buf].modifiable = true
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, drawn.lines)
    vim.bo[buf].modifiable = false
    state.rows = drawn.rows
    if #drawn.rows > 0 then
      state.index = math.min(state.index, #drawn.rows)
      current.place(buf, shown_in, drawn.rows, state.index)
    else
      vim.api.nvim_win_set_cursor(shown_in, drawn.cursor)
    end
    map(buf, "<CR>", function()
      local line = vim.api.nvim_win_get_cursor(0)[1]
      for _, placed in ipairs(drawn.rows) do
        if placed.line == line then
          open(placed.row)
        end
      end
    end)
    for _, action in ipairs(built.actions) do
      map(buf, action.key, action.run)
    end
    for digit = 1, 9 do
      pcall(vim.keymap.del, "n", tostring(digit), { buffer = buf })
    end
    for _, rows in ipairs({ built.changed, built.tasks, built.recent, built.pins }) do
      for _, row in ipairs(rows) do
        map(buf, row.key, function()
          open(row)
        end)
      end
    end
    vim.api.nvim_buf_clear_namespace(buf, namespace, 0, -1)
    for _, highlight in ipairs(drawn.highlights) do
      vim.api.nvim_buf_set_extmark(buf, namespace, highlight.line, highlight.from, {
        end_col = highlight.to,
        hl_group = highlight.group,
      })
    end
  end

  draw()
  if config.tasks then
    source.load(config.tasks, facts.root, tools, function(answer)
      if vim.api.nvim_buf_is_valid(buf) then
        facts.tasks = answer
        draw()
      end
    end)
  end
  if config.ignored == false then
    local root = tools.realpath(facts.root)
    local inside = {}
    for _, path in ipairs(facts.recent) do
      local real = tools.realpath(vim.fs.normalize(path))
      if vim.startswith(real, root .. "/") then
        table.insert(inside, real)
      end
    end
    tools.ignored(facts.root, inside, function(ignored)
      if vim.api.nvim_buf_is_valid(buf) then
        facts.ignored = ignored or {}
        draw()
      end
    end)
  end
  local resized = vim.api.nvim_create_autocmd("WinResized", { callback = draw })
  vim.api.nvim_create_autocmd("BufWipeout", {
    buffer = buf,
    callback = function()
      vim.api.nvim_del_autocmd(resized)
    end,
  })
  for field, question in pairs({ status = git.status, unstaged = git.unstaged, staged = git.staged, commit = git.log }) do
    tools.git(facts.root, question, function(answer)
      if vim.api.nvim_buf_is_valid(buf) then
        facts[field] = answer
        draw()
      end
    end)
  end
end

return M
