local launch = require("pantry.ansible.core.launch")
local options_core = require("pantry.ansible.results.core.options")
local results = require("pantry.ansible.results.core.results")

local M = {}

local TASK_SECTIONS = { tasks = true, pre_tasks = true, post_tasks = true }
local NESTED = { block = true, rescue = true, always = true }

local indent = function(line)
  return #line:match("^ *")
end

local skip = function(line)
  return line:match("^%s*$") or line:match("^%s*#") or line:match("^%-%-%-") or line:match("^%.%.%.")
end

local dash = function(line)
  local spaces = line:match("^( *)%- ") or line:match("^( *)%-$")
  return spaces and #spaces
end

local key_of = function(line)
  return line:match("^ *%- +([%w_]+):") or line:match("^ *([%w_]+):")
end

local items = function(lines, first, last, at)
  local found = {}
  for row = first, last do
    local line = lines[row]
    if not skip(line) then
      if dash(line) == at then
        found[#found + 1] = { first = row, last = row, at = at }
      elseif indent(line) <= at or #found == 0 then
        break
      else
        found[#found].last = row
      end
    end
  end
  return found
end

local first_row = function(lines, first, last)
  for row = first, last do
    if not skip(lines[row]) then
      return row
    end
  end
end

local keys = function(lines, item)
  local found, at = {}, item.at + 2
  for row = item.first, item.last do
    local line = lines[row]
    local key = key_of(line)
    if key and not skip(line) and (row == item.first or (indent(line) == at and not dash(line))) then
      found[#found + 1] = { name = key, row = row }
    end
  end
  for index, key in ipairs(found) do
    key.last = found[index + 1] and found[index + 1].row - 1 or item.last
  end
  return found
end

local sequence = function(lines, key)
  local row = first_row(lines, key.row + 1, key.last)
  return row and dash(lines[row]) and items(lines, row, key.last, dash(lines[row])) or {}
end

local nested_rows = function(lines, item)
  local rows = {}
  for _, key in ipairs(keys(lines, item)) do
    if NESTED[key.name] then
      for _, child in ipairs(sequence(lines, key)) do
        rows[#rows + 1] = child
      end
    end
  end
  return rows
end

local inside = function(spans, row)
  for _, span in ipairs(spans) do
    if row >= span.first and row <= span.last then
      return true
    end
  end
  return false
end

local choose = function(lines, candidates, from, to)
  local chosen = {}
  for _, item in ipairs(candidates) do
    if item.last >= from and item.first <= to then
      local nested = nested_rows(lines, item)
      if inside(nested, from) or inside(nested, to) then
        return nil, "nested"
      end
      chosen[#chosen + 1] = item
    end
  end
  if #chosen == 0 then
    return nil, "no_task"
  end
  return chosen
end

M.plays = function(lines)
  local row = first_row(lines, 1, #lines)
  if not row or not dash(lines[row]) then
    return {}
  end
  local plays = items(lines, row, #lines, dash(lines[row]))
  for _, play in ipairs(plays) do
    play.sections = {}
    for _, key in ipairs(keys(lines, play)) do
      play.sections[#play.sections + 1] = key
      key.items = sequence(lines, key)
    end
  end
  return plays
end

M.pick = function(lines, from, to, kind)
  if kind == "tasks" then
    local row = first_row(lines, 1, #lines)
    local top = row and dash(lines[row]) and items(lines, row, #lines, dash(lines[row])) or {}
    local chosen, problem = choose(lines, top, from, to)
    return chosen and { items = chosen }, problem
  end
  local picked
  for _, play in ipairs(M.plays(lines)) do
    for _, section in ipairs(play.sections) do
      if #section.items > 0 and section.items[1].first <= to and section.last >= from then
        if not TASK_SECTIONS[section.name] then
          return nil, section.name == "handlers" and "handler" or "no_task"
        end
        local chosen, problem = choose(lines, section.items, from, to)
        if problem == "nested" then
          return nil, problem
        elseif chosen then
          if picked and picked.play ~= play then
            return nil, "plays"
          end
          picked = picked or { play = play, items = {} }
          vim.list_extend(picked.items, chosen)
        end
      end
    end
  end
  if not picked then
    return nil, "no_task"
  end
  return picked
end

local shifted = function(lines, item, at)
  local by = at - item.at
  local out = {}
  for row = item.first, item.last do
    local line = lines[row]
    if by >= 0 then
      out[#out + 1] = line == "" and line or (" "):rep(by) .. line
    else
      out[#out + 1] = line:gsub("^" .. (" "):rep(math.min(-by, indent(line))), "")
    end
  end
  return out
end

local add_items = function(out, spans, lines, chosen, at)
  for _, item in ipairs(chosen) do
    spans[#spans + 1] = { from = #out + 1, count = item.last - item.first + 1, line = item.first }
    vim.list_extend(out, shifted(lines, item, at))
  end
end

M.playbook = function(lines, picked)
  local play = picked.play
  local out, spans, cut = {}, {}, {}
  for _, section in ipairs(play.sections) do
    if TASK_SECTIONS[section.name] or section.name == "handlers" or section.name == "roles" then
      cut[#cut + 1] = { first = section.row, last = section.last }
    end
  end
  for row = play.first, play.last do
    if not inside(cut, row) and not skip(lines[row]) then
      out[#out + 1] = lines[row]
    end
  end
  if inside(cut, play.first) and out[1] then
    out[1] = (" "):rep(play.at) .. "- " .. out[1]:sub(play.at + 3)
  end
  out[#out + 1] = (" "):rep(play.at + 2) .. "tasks:"
  add_items(out, spans, lines, picked.items, play.at + 4)
  for _, section in ipairs(play.sections) do
    if section.name == "handlers" then
      for row = section.row, section.last do
        out[#out + 1] = lines[row]
      end
    end
  end
  return out, spans
end

M.tasks_file = function(lines, picked)
  local out, spans = {}, {}
  add_items(out, spans, lines, picked.items, 0)
  return out, spans
end

M.depends = function(meta)
  for row, line in ipairs(meta) do
    local value = line:match("^dependencies:%s*(.-)%s*$")
    if value then
      if value ~= "" then
        return value ~= "[]"
      end
      local next_row = first_row(meta, row + 1, #meta)
      return next_row ~= nil and dash(meta[next_row]) ~= nil
    end
  end
  return false
end

M.stale = function(names, alive)
  return vim.tbl_filter(function(name)
    local pid = name:match("^%.pantry%-task%-(%d+)%-%d+%.yml$")
    return pid ~= nil and not alive(tonumber(pid))
  end, names)
end

M.spec = function(task)
  local target, source = task.target, task.source
  local temp = vim.fs.joinpath(vim.fs.dirname(source.path), task.file)
  local spec = {
    root = target.root,
    kind = "playbook",
    path = source.path,
    name = task.name,
    mode = "run",
    playbook = temp,
  }
  local chosen = vim.tbl_extend("force", task.options, { tags = {}, limit = task.hosts, check = false })
  local lines, spans
  if task.kind == "playbook" then
    lines, spans = M.playbook(source.lines, task.picked)
    spec.files = { [temp] = lines }
  else
    lines, spans = M.tasks_file(source.lines, task.picked)
    spec.playbook = vim.fs.joinpath(vim.fs.dirname(vim.fs.dirname(target.path)), task.file)
    local tasks_from = results.relative(target.path .. "/tasks", temp)
    spec.files = {
      [temp] = lines,
      [spec.playbook] = launch.role_playbook(target, table.concat(task.hosts, ","), tasks_from),
    }
    chosen.limit = {}
  end
  spec.remap = vim.tbl_map(function(span)
    return { temp = temp, from = span.from, count = span.count, source = source.path, line = span.line }
  end, spans)
  spec = options_core.apply(spec, chosen)
  spec.narrowed = true
  return spec
end

return M
