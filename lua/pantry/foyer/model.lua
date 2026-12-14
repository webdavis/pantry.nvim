local numstat = require("pantry.foyer.numstat")
local pins = require("pantry.foyer.pins")

local M = {}

local file_row = function(path, root)
  local folder = vim.endswith(path, "/") and "/" or ""
  return { target = path, path = path, text = (vim.fs.relpath(root, path) or path) .. folder }
end

local changed = function(config, facts)
  local is_measured = facts.unstaged ~= nil and facts.staged ~= nil
  local counts = is_measured and numstat.counts({ facts.unstaged, facts.staged }, facts.root) or {}
  local rows = {}
  for _, file in ipairs(facts.files or {}) do
    if config.untracked or file.status ~= "?" then
      local row, count = file_row(file.path, facts.root), counts[file.path] or {}
      row.status, row.added, row.removed = file.status, count.added, count.removed
      if file.status == "D" or vim.endswith(file.path, "/") then
        row.target = nil
      end
      table.insert(rows, row)
    end
  end
  return { title = "Changed", counted = true, cap = config.limit, rows = rows }
end

local recent = function(config, facts, room)
  if not facts.files then
    return { title = "Recent", rows = {} }
  end
  local taken, folders = {}, {}
  for _, file in ipairs(facts.files) do
    taken[file.path] = true
    if file.status == "?" and vim.endswith(file.path, "/") then
      table.insert(folders, file.path)
    end
  end
  local is_inside_folder = function(path)
    return vim.iter(folders):any(function(folder)
      return vim.startswith(path, folder)
    end)
  end
  local is_kept = function(path)
    local is_listed = taken[path] or is_inside_folder(path)
    return not is_listed and (config.ignored or (facts.ignored ~= nil and not facts.ignored[path]))
  end
  local rows = {}
  for _, path in ipairs(facts.recent) do
    if #rows < room and is_kept(path) then
      taken[path] = true
      table.insert(rows, file_row(path, facts.root))
    end
  end
  return { title = "Recent", rows = rows }
end

local right = function(item)
  local priority = type(item.priority) == "number" and ("P" .. item.priority) or item.priority
  local parts = vim.tbl_filter(function(part)
    return part ~= nil
  end, { item.due, priority })
  return #parts > 0 and table.concat(parts, "  ") or nil
end

local tasks = function(options, answer)
  local section = { title = options.title, context = answer.name, rows = {} }
  if answer.problem then
    section.rows[1] = { text = answer.problem }
    return section
  end
  for index, item in ipairs(vim.list_slice(answer.items, 1, options.limit)) do
    local target = (item.path or options.open) and ("task " .. index) or nil
    table.insert(section.rows, { target = target, item = item, text = item.text, right = right(item) })
  end
  return section
end

local project = function(config, facts)
  local rows = {}
  for _, pin in ipairs(pins.present(config.pins, facts.root, facts.pins)) do
    table.insert(rows, { target = "pin " .. pin.key, key = pin.key, path = pin.path, text = pin.name })
  end
  for key, action in vim.spairs(config.actions) do
    table.insert(rows, { target = "action " .. key, key = key, action = action.action, text = action.desc })
  end
  return { title = "Project files", rows = rows }
end

M.has_choice = function(built)
  for _, section in ipairs(built.sections) do
    for _, row in ipairs(section.rows) do
      if row.target then
        return true
      end
    end
  end
  return false
end

M.build = function(config, facts)
  local first = changed(config, facts)
  local all = {
    first,
    recent(config, facts, math.max(config.limit - #first.rows, facts.recent_drawn or 0)),
    config.tasks and facts.tasks and tasks(config.tasks, facts.tasks),
    project(config, facts),
  }
  local sections = {}
  for index = 1, 4 do
    if all[index] and #all[index].rows > 0 then
      table.insert(sections, all[index])
    end
  end
  return { header = { folder = vim.fs.basename(facts.root), branch = facts.branch }, sections = sections }
end

return M
