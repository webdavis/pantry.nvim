local changed = require("pantry.foyer.changed")
local git = require("pantry.foyer.git")
local numstat = require("pantry.foyer.numstat")
local pins = require("pantry.foyer.pins")
local rows = require("pantry.foyer.rows")
local time = require("pantry.foyer.time")

local M = {}

local KEYED_ROWS = 9

local header = function(facts)
  local commit = git.commit(facts.commit)
  return {
    folder = vim.fs.basename(facts.root),
    path = facts.path,
    branch = changed.branch(facts.status),
    tracking = changed.tracking(facts.status),
    commit = commit and { age = time.age(commit.time, facts.now), subject = commit.subject },
  }
end

local file_row = function(row, file, root, count)
  row.path = file.canonical or file.path
  row.name, row.directory = rows.display(row.path, root)
  row.status, row.word = file.status, file.word
  if count then
    row.added, row.removed = count.added, count.removed
  end
  return row
end

local actions = function(config)
  local listed = {}
  for key, action in vim.spairs(config.actions) do
    table.insert(listed, { key = key, desc = action.desc, action = action.action })
  end
  return listed
end

M.build = function(config, facts)
  local model = { header = header(facts), changed = {}, tasks = {}, recent = {} }
  model.pins = pins.present(config.pins, facts.root, facts.pins)
  model.actions = actions(config)
  local index = 0
  local next_key = function()
    index = index + 1
    return rows.key(index)
  end

  local answer = config.tasks and facts.tasks or nil
  local items = answer and answer.items or {}
  local open = vim.list_slice(items, 1, math.min(config.tasks and config.tasks.limit or 0, KEYED_ROWS))
  model.source = answer and { title = config.tasks.title, name = answer.name, open = #items, problem = answer.problem }
  local uncommitted = changed.ordered(facts.changed, config.untracked)
  local is_measured = facts.unstaged ~= nil and facts.staged ~= nil
  local counts = is_measured and numstat.counts({ facts.unstaged, facts.staged }, facts.root) or {}
  model.work = { files = #uncommitted }
  for _, file in ipairs(uncommitted) do
    local count = counts[file.path]
    if count then
      model.work.added = (model.work.added or 0) + count.added
      model.work.removed = (model.work.removed or 0) + count.removed
    end
  end
  local recent = facts.recent
  if config.ignored == false then
    local is_kept = function(path)
      return not facts.ignored[path]
    end
    recent = facts.ignored and vim.tbl_filter(is_kept, recent) or {}
  end
  if not config.untracked then
    local untracked = {}
    for _, file in ipairs(facts.changed) do
      untracked[file.canonical or file.path] = file.status == "??"
    end
    recent = vim.tbl_filter(function(path)
      return not untracked[path]
    end, recent)
  end
  local room = math.min(config.limit, KEYED_ROWS - #open)
  local files = rows.rank(uncommitted, recent, room)
  local is_changed = function(file)
    return file.status ~= nil
  end

  for _, file in ipairs(vim.tbl_filter(is_changed, files)) do
    table.insert(model.changed, file_row(next_key(), file, facts.project, counts[file.path]))
  end
  for _, item in ipairs(open) do
    local task = { item = item, text = item.text, due = item.due, priority = item.priority }
    table.insert(model.tasks, vim.tbl_extend("error", next_key(), task))
  end
  for _, file in ipairs(files) do
    if not is_changed(file) then
      table.insert(model.recent, file_row(next_key(), file, facts.project))
    end
  end
  return model
end

return M
