local changed = require("pantry.foyer.changed")
local git = require("pantry.foyer.git")
local numstat = require("pantry.foyer.numstat")
local pins = require("pantry.foyer.pins")
local rows = require("pantry.foyer.rows")

local M = {}

local KEYED_ROWS = 9

local age = function(time, now)
  return time and time <= now and now - time or nil
end

local header = function(facts)
  local commit = git.commit(facts.commit)
  return {
    folder = vim.fs.basename(facts.root),
    path = vim.fn.fnamemodify(facts.root, ":~"),
    branch = changed.branch(facts.status),
    tracking = changed.tracking(facts.status),
    commit = commit and { age = age(commit.time, facts.now), subject = commit.subject },
  }
end

local file_row = function(key, file, root, facts)
  local row = vim.tbl_extend("force", key, file)
  row.name, row.directory = rows.display(file.path, root)
  local mtime = facts.mtime(file.path)
  row.age = age(mtime, facts.now)
  return row
end

local actions = function(config)
  local listed = {}
  for key, action in vim.spairs(config.actions) do
    table.insert(listed, { key = key, label = action.label, run = action.run })
  end
  return listed
end

M.build = function(config, facts)
  local model = { header = header(facts), changed = {}, tasks = {}, recent = {} }
  model.pins = pins.present(config.pins, facts.root, facts.exists)
  model.actions = actions(config)
  local index = 0
  local next_key = function()
    index = index + 1
    return rows.key(index)
  end

  local answer = config.tasks and facts.tasks or nil
  local items = answer and answer.items or {}
  local open = vim.list_slice(items, 1, math.min(config.tasks and config.tasks.count or 0, KEYED_ROWS))
  model.source = answer and { title = config.tasks.title, name = answer.name, open = #items, problem = answer.problem }
  local real = function(path)
    return facts.realpath(vim.fs.normalize(path))
  end
  local root = real(facts.root)
  local uncommitted = changed.ordered(changed.files(facts.status, facts.root), config.untracked)
  local is_measured = facts.unstaged ~= nil and facts.staged ~= nil
  local counts = is_measured and numstat.counts({ facts.unstaged, facts.staged }, facts.root) or {}
  model.work = { files = #uncommitted }
  for _, file in ipairs(uncommitted) do
    local count = counts[file.path]
    if count then
      file.added, file.removed = count.added, count.removed
      model.work.added = (model.work.added or 0) + count.added
      model.work.removed = (model.work.removed or 0) + count.removed
    end
    file.path = real(file.path)
  end
  local is_inside = function(path)
    return vim.startswith(path, root .. "/")
  end
  local recent = vim.tbl_filter(is_inside, vim.tbl_map(real, vim.tbl_filter(facts.exists, facts.recent)))
  if config.ignored == false then
    local is_kept = function(path)
      return not facts.ignored[path]
    end
    recent = facts.ignored and vim.tbl_filter(is_kept, recent) or {}
  end
  local room = math.min(config.limit, KEYED_ROWS - #open)
  local files = rows.rank(uncommitted, recent, room)
  local is_changed = function(file)
    return file.status ~= nil
  end

  for _, file in ipairs(vim.tbl_filter(is_changed, files)) do
    table.insert(model.changed, file_row(next_key(), file, root, facts))
  end
  for _, item in ipairs(open) do
    local task = { item = item, text = item.text, due = item.due, priority = item.priority }
    table.insert(model.tasks, vim.tbl_extend("error", next_key(), task))
  end
  for _, file in ipairs(files) do
    if not is_changed(file) then
      table.insert(model.recent, file_row(next_key(), file, root, facts))
    end
  end
  return model
end

return M
