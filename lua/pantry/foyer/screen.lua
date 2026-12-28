local changed = require("pantry.foyer.changed")
local current = require("pantry.foyer.current")
local cursor = require("pantry.foyer.cursor")
local cut = require("pantry.foyer.cut")
local footers = require("pantry.foyer.footer")
local git = require("pantry.foyer.git")
local keys = require("pantry.keys")
local layout = require("pantry.foyer.layout")
local model = require("pantry.foyer.model")
local project_files = require("pantry.foyer.project")
local source = require("pantry.foyer.source")
local start = require("pantry.foyer.start")

local M = {}

local namespace = vim.api.nvim_create_namespace("pantry.foyer")

local BARE = {
  number = false,
  relativenumber = false,
  signcolumn = "no",
  foldcolumn = "0",
  foldenable = false,
  list = false,
  cursorline = false,
  cursorcolumn = false,
  colorcolumn = "",
  spell = false,
  wrap = false,
  statuscolumn = "",
  winbar = "",
  fillchars = "eob: ",
  scrolloff = 1,
}

local FIRST_PAINT_WAIT = 150
local NOTHING = "No project items"
local NAME = "pantry://foyer"

local QUESTIONS = { status = git.status, unstaged = git.unstaged, staged = git.staged }

local map = function(buf, key, run)
  vim.keymap.set("n", key, run, { buffer = buf, nowait = true })
end

local open_buffer = function(before, win)
  local buf = vim.api.nvim_create_buf(false, true)
  local named, problem = pcall(vim.api.nvim_buf_set_name, buf, NAME)
  if not named then
    vim.api.nvim_buf_delete(buf, { force = true })
    error(problem, 0)
  end
  vim.bo[buf].bufhidden = "wipe"
  vim.b[buf].pantry_foyer = before
  vim.api.nvim_win_set_buf(win, buf)
  for name, value in pairs(BARE) do
    vim.wo[win][0][name] = value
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

local hold_view = function(buf, win)
  local last_topline = math.max(1, vim.api.nvim_buf_line_count(buf) - vim.api.nvim_win_get_height(win) + 1)
  vim.api.nvim_win_call(win, function()
    local view = vim.fn.winsaveview()
    if view.leftcol > 0 or view.topline > last_topline then
      vim.fn.winrestview({ leftcol = 0, topline = math.min(view.topline, last_topline) })
    end
  end)
end

local map_rows = function(buf, mappings, placed, open)
  mappings.unmap()
  local bind = function(key, run)
    mappings.map("n", key, run, { buffer = buf, nowait = true })
  end
  local bound = {}
  for _, row in ipairs(placed) do
    if row.key then
      bound[row.key] = true
      bind(row.key, function()
        open(row.row)
      end)
    end
  end
  for digit = 0, 9 do
    if not bound[tostring(digit)] then
      bind(tostring(digit), function() end)
    end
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

local waiting = {}

M.close = function()
  for stop in pairs(waiting) do
    stop()
  end
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_valid(buf) and vim.b[buf].pantry_foyer then
      leave(buf)
    end
  end
end

M.show = function(config, tools, at_start, host)
  host = host or vim.api.nvim_get_current_win()
  if vim.b[vim.api.nvim_win_get_buf(host)].pantry_foyer then
    vim.api.nvim_set_current_win(host)
    return
  end
  local project = project_files.new(tools.root(), tools)
  local oldfiles = tools.recent()
  local facts = { root = project.root, recent = project.recent(oldfiles) }
  local open_task = config.tasks and config.tasks.open or function(item, root)
    source.open(item, root, tools)
  end
  local state = { rows = {}, keys = {}, expanded = {} }
  local draw
  local open = function(row)
    if row.more then
      state.expanded[row.more] = true
      state.target = row.next
      draw(false)
    elseif row.item then
      open_task(row.item, facts.root)
    elseif row.action then
      row.action()
    else
      tools.open(row.path)
    end
  end
  local mappings = keys.new()
  local footer = footers.new()
  local buf
  local waited = false

  local answered = {}

  local plan = function(built, height, fresh)
    local pending_tasks = config.tasks and not answered.tasks
    local kept = { shown = {} }
    if not fresh then
      kept = { shown = state.shown, gaps = state.gaps }
    end
    local planned = cut.fit(built.sections, {
      expanded = state.expanded,
      shown = kept.shown,
      gaps = kept.gaps,
      reserve = pending_tasks and math.min(config.tasks.limit, 2) or nil,
    }, height, config.hint)
    state.gaps, state.shown = planned.gaps, {}
    for index, section in ipairs(built.sections) do
      state.shown[section.title] = planned.shown[index]
    end
    return planned
  end

  local build = function()
    facts.recent = project.recent(oldfiles)
    facts.pins = project.pins(config.pins)
    local built = model.build(config, facts)
    for _, section in ipairs(built.sections) do
      if section.title == "Recent" then
        facts.recent_drawn = #section.rows
      end
    end
    return built
  end

  draw = function(fresh)
    local built = build()
    local win = vim.fn.win_findbuf(buf)[1]
    local window = { width = vim.api.nvim_win_get_width(win), height = vim.api.nvim_win_get_height(win) }
    local drawn = layout.draw(built, config, window, plan(built, window.height, fresh), state.keys)
    paint(buf, drawn)
    local was = current.find(state.rows, state.target)
    state.keys = drawn.keys
    state.rows = drawn.rows
    local selected = current.find(state.rows, state.target)
      or (was and current.nearest(state.rows, was.line))
      or state.rows[1]
    local room = window.height - (drawn.footer and 1 or 0)
    vim.api.nvim_win_call(win, function()
      vim.fn.winrestview({ topline = cursor.topline(selected and selected.line or 1, room) })
    end)
    if selected then
      state.target = selected.row.target
      current.place(buf, win, selected)
    end
    state.footer = drawn.footer
    if drawn.footer then
      footer.show(win, drawn.footer)
    end
    map_rows(buf, mappings, drawn.rows, open)
  end

  local jobs = {}
  local closed = false
  local window_events = {}
  local close
  close = function()
    if closed then
      return
    end
    closed = true
    waiting[close] = nil
    footer.hide()
    for _, autocmd in ipairs(window_events) do
      vim.api.nvim_del_autocmd(autocmd)
    end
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
      if buf and not vim.api.nvim_buf_is_valid(buf) then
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

  local is_pending = function()
    return not answered.status
      or (config.ignored == false and not answered.ignored)
      or (config.tasks and not answered.tasks)
      or false
  end

  local asked_from = vim.api.nvim_get_current_buf()
  local before = vim.api.nvim_win_get_buf(host)
  local before_tick = vim.api.nvim_buf_get_changedtick(before)
  local is_same_place = function()
    return vim.api.nvim_get_current_buf() == asked_from
      and vim.api.nvim_win_is_valid(host)
      and vim.api.nvim_win_get_buf(host) == before
  end
  local open_screen = function()
    waiting[close] = nil
    M.close()
    local opened, result = pcall(open_buffer, before, host)
    if not opened then
      close()
      error(result, 0)
    end
    buf = result
    if not at_start then
      vim.api.nvim_set_current_win(host)
    end
    current.follow(buf, state)
    map(buf, "q", function()
      leave(buf)
    end)
    map(buf, "<CR>", function()
      local selected = current.find(state.rows, state.target)
      if selected then
        open(selected.row)
      end
    end)
    window_events[1] = vim.api.nvim_create_autocmd("WinResized", {
      callback = while_open(function()
        draw(true)
      end),
    })
    local hold = while_open(function()
      local win = vim.fn.win_findbuf(buf)[1]
      hold_view(buf, win)
      if state.footer then
        footer.show(win, state.footer)
      end
    end)
    window_events[2] = vim.api.nvim_create_autocmd("WinScrolled", {
      callback = function()
        hold()
        -- Neovim reports no second scroll to the line of the last one, so a fast wheel is caught here.
        vim.schedule(hold)
      end,
    })
    vim.api.nvim_create_autocmd("BufWipeout", { buffer = buf, callback = close })
    draw(true)
    vim.bo[buf].filetype = "pantry-foyer"
  end

  local try_open = function(is_late)
    local step = start.step({
      has_choice = model.has_choice(build()),
      same_buffer = is_same_place(),
      unchanged = vim.api.nvim_buf_get_changedtick(before) == before_tick,
      is_late = is_late,
      mode = tools.mode(),
      is_pending = is_pending(),
      at_start = at_start,
    })
    if step == "open" then
      open_screen()
    elseif step ~= "wait" then
      if step == "say" then
        tools.notify(NOTHING)
      end
      close()
    end
  end

  local learn = function(field)
    return while_open(function(answer)
      facts[field], answered[field] = answer, true
      if field == "status" then
        facts.files = changed.files(answer, facts.root)
        facts.branch = changed.branch(answer)
      end
      if buf then
        draw(false)
      elseif waited then
        try_open(true)
      end
    end)
  end

  for field, question in pairs(QUESTIONS) do
    track(tools.git(facts.root, question, learn(field)))
  end
  if config.ignored == false then
    local learn_ignored = learn("ignored")
    track(tools.ignored(facts.root, facts.recent, function(ignored)
      learn_ignored(ignored or {})
    end))
  end
  if config.tasks then
    local task_tools = {
      read = tools.read,
      run = function(argv, cwd, done)
        return tools.run(argv, cwd, while_open(done))
      end,
    }
    track(source.load(config.tasks, facts.root, task_tools, learn("tasks")))
  end
  tools.wait(FIRST_PAINT_WAIT, function()
    return answered.status and (config.ignored or answered.ignored) or false
  end)
  waited = true
  try_open(false)
  if not buf and not closed then
    waiting[close] = true
  end
end

return M
