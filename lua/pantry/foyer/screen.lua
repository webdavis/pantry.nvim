local changed = require("pantry.foyer.changed")
local current = require("pantry.foyer.current")
local git = require("pantry.foyer.git")
local keys = require("pantry.keys")
local layout = require("pantry.foyer.layout")
local model = require("pantry.foyer.model")
local project_files = require("pantry.foyer.project")
local source = require("pantry.foyer.source")

local M = {}

local namespace = vim.api.nvim_create_namespace("pantry.foyer")

local BARE = {
  number = false,
  relativenumber = false,
  signcolumn = "no",
  foldcolumn = "0",
  list = false,
  cursorline = false,
  cursorcolumn = false,
  colorcolumn = "",
  spell = false,
  wrap = false,
  statuscolumn = "",
  winbar = "",
  fillchars = "eob: ",
}

local NAME = "pantry://foyer"

local QUESTIONS = { status = git.status, unstaged = git.unstaged, staged = git.staged, commit = git.log }

local map = function(buf, key, run)
  vim.keymap.set("n", key, run, { buffer = buf, nowait = true })
end

local open_buffer = function(before)
  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_name(buf, NAME)
  vim.bo[buf].bufhidden = "wipe"
  vim.b[buf].pantry_foyer = before
  vim.api.nvim_set_current_buf(buf)
  for name, value in pairs(BARE) do
    vim.wo[0][0][name] = value
  end
  return buf
end

local paint = function(buf, drawn)
  vim.bo[buf].modifiable = true
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, drawn.lines)
  vim.bo[buf].modifiable = false
  vim.api.nvim_buf_clear_namespace(buf, namespace, 0, -1)
  for _, highlight in ipairs(drawn.highlights) do
    vim.api.nvim_buf_set_extmark(buf, namespace, highlight.line, highlight.from, {
      end_col = highlight.to,
      hl_group = highlight.group,
    })
  end
end

local map_rows = function(buf, mappings, drawn, open)
  mappings.unmap()
  local occupied = {}
  for _, mapping in ipairs(vim.api.nvim_buf_get_keymap(buf, "n")) do
    occupied[vim.keycode(mapping.lhs)] = true
  end
  local bind = function(key, run)
    if not occupied[vim.keycode(key)] then
      occupied[vim.keycode(key)] = true
      mappings.map("n", key, run, { buffer = buf, nowait = true })
    end
  end
  local bind_file = function(row)
    bind(row.key, function()
      open(row)
    end)
  end
  for _, action in ipairs(drawn.actions) do
    bind(action.key, action.action)
  end
  for _, placed in ipairs(drawn.rows) do
    bind_file(placed.row)
  end
  for _, pin in ipairs(drawn.pins) do
    bind_file(pin)
  end
  for digit = 0, 9 do
    bind(tostring(digit), function() end)
  end
end

local leave = function(buf)
  local before = vim.b[buf].pantry_foyer
  for _, win in ipairs(vim.fn.win_findbuf(buf)) do
    if vim.api.nvim_buf_is_valid(before) then
      vim.api.nvim_win_set_buf(win, before)
    else
      vim.api.nvim_win_call(win, vim.cmd.enew)
    end
  end
  if vim.api.nvim_buf_is_valid(buf) then
    vim.api.nvim_buf_delete(buf, { force = true })
  end
end

M.close = function()
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.b[buf].pantry_foyer then
      leave(buf)
    end
  end
end

M.show = function(config, tools)
  if vim.b.pantry_foyer then
    return
  end
  local before = vim.api.nvim_get_current_buf()
  M.close()
  local buf = open_buffer(before)
  local root = tools.root()
  local project = project_files.new(root, tools)
  local recent = tools.recent()
  local facts = {
    root = root,
    path = project.path,
    project = project.root,
    changed = {},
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
  local mappings = keys.new()

  local draw = function()
    facts.recent = project.recent(recent)
    facts.pins = project.pins(config.pins)
    local built = model.build(config, facts)
    project.date(built, facts.now)
    local win = vim.fn.win_findbuf(buf)[1]
    local window = { width = vim.api.nvim_win_get_width(win), height = vim.api.nvim_win_get_height(win) }
    local drawn = layout.draw(built, config, window)
    paint(buf, drawn)
    state.rows = drawn.rows
    if #drawn.rows > 0 then
      state.index = math.min(state.index, #drawn.rows)
      current.place(buf, win, drawn.rows, state.index)
    else
      vim.api.nvim_win_set_cursor(win, drawn.cursor)
    end
    map_rows(buf, mappings, drawn, open)
  end

  local jobs = {}
  local closed = false
  local resized
  local close = function()
    if closed then
      return
    end
    closed = true
    vim.api.nvim_del_autocmd(resized)
    for _, cancel in ipairs(jobs) do
      cancel()
    end
    jobs = nil
  end

  local while_open = function(callback)
    return function(...)
      if closed then
        return
      end
      if not vim.api.nvim_buf_is_valid(buf) then
        close()
        return
      end
      callback(...)
    end
  end

  local track = function(cancel)
    if not cancel then
      return
    end
    if closed then
      cancel()
    else
      table.insert(jobs, cancel)
    end
  end

  local learn = function(field)
    return while_open(function(answer)
      facts[field] = answer
      if field == "status" then
        facts.changed = project.changed(changed.files(answer, root))
      end
      draw()
    end)
  end

  current.follow(buf, state)
  map(buf, "q", function()
    leave(buf)
  end)
  map(buf, "<CR>", function()
    local line = vim.api.nvim_win_get_cursor(0)[1]
    for _, placed in ipairs(state.rows) do
      if placed.line == line then
        open(placed.row)
      end
    end
  end)
  resized = vim.api.nvim_create_autocmd("WinResized", { callback = while_open(draw) })
  vim.api.nvim_create_autocmd("BufWipeout", { buffer = buf, callback = close })

  draw()
  vim.bo[buf].filetype = "pantry-foyer"
  if config.tasks and not closed then
    local task_tools = {
      read = tools.read,
      run = function(argv, cwd, done)
        return tools.run(argv, cwd, while_open(done))
      end,
    }
    track(source.load(config.tasks, facts.root, task_tools, learn("tasks")))
  end
  if config.ignored == false and not closed then
    local learn_ignored = learn("ignored")
    track(tools.ignored(root, facts.recent, function(ignored)
      learn_ignored(ignored or {})
    end))
  end
  for field, question in pairs(QUESTIONS) do
    if closed then
      break
    end
    track(tools.git(facts.root, question, learn(field)))
  end
end

return M
