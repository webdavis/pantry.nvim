local card = require("pantry.foyer.card")
local path = require("pantry.foyer.cards.path")
local time = require("pantry.foyer.time")

local M = {}

local cells = vim.fn.strdisplaywidth

local MARKS = { modified = "●", staged = "✓", deleted = "✗", new = "✚", renamed = "→" }
local STEPS = { 1, 10, 20, 40, 80 }

local pad_right = function(text, width)
  return text .. string.rep(" ", width - cells(text))
end

local pad_left = function(text, width)
  return string.rep(" ", width - cells(text)) .. text
end

local bar = function(row)
  local total, filled = (row.added or 0) + (row.removed or 0), 0
  for _, step in ipairs(STEPS) do
    filled = filled + (total >= step and 1 or 0)
  end
  return string.rep("▰", filled) .. string.rep("▱", #STEPS - filled)
end

local plus = function(row)
  return (row.added or 0) > 0 and ("+" .. row.added) or ""
end

local minus = function(row)
  return (row.removed or 0) > 0 and ("−" .. row.removed) or ""
end

local widest = function(rows, text_of)
  local width = 0
  for _, row in ipairs(rows) do
    width = math.max(width, cells(text_of(row)))
  end
  return width
end

local age = function(row)
  return row.age and time.short(row.age) or ""
end

local numbers = function(row, columns)
  if row.status == "??" then
    return { { "untracked", "PantryFoyerUntracked" } }
  elseif row.added == nil then
    return {}
  end
  local parts = {}
  if columns.plus > 0 then
    vim.list_extend(parts, { { pad_right(plus(row), columns.plus), "PantryFoyerAdded" }, { " " } })
  end
  if columns.minus > 0 then
    vim.list_extend(parts, { { pad_right(minus(row), columns.minus), "PantryFoyerRemoved" }, { " " } })
  end
  if #parts > 0 then
    table.insert(parts, { " " })
  end
  local group = (row.removed or 0) > (row.added or 0) and "PantryFoyerRemoved" or "PantryFoyerAdded"
  return vim.list_extend(parts, { { bar(row), group } })
end

local right_of = function(row, columns)
  local right = numbers(row, columns)
  table.insert(right, 1, { string.rep(" ", columns.numbers - card.width(right)) })
  if columns.age > 0 then
    vim.list_extend(right, { { "  " }, { pad_left(age(row), columns.age), "PantryFoyerTime" } })
  end
  return right
end

local NAME_ROOM = 4

local left_of = function(row, options, room)
  local word = row.word
  local prefix = { { MARKS[word] .. " ", "PantryFoyer" .. word:gsub("^%l", string.upper) } }
  if room - 12 >= NAME_ROOM then
    table.insert(prefix, { pad_right(word, 8), prefix[1][2] })
    table.insert(prefix, { "  " })
  end
  return vim.list_extend(prefix, path.segments(row, options, room - card.width(prefix)))
end

local summary = function(work)
  local files = work.files == 1 and "1 file" or (work.files .. " files")
  if work.added == nil then
    return files
  end
  return ("%s · +%d −%d"):format(files, work.added, work.removed)
end

M.card = function(model, options, width)
  if #model.changed == 0 then
    return nil
  end
  local columns =
    { plus = widest(model.changed, plus), minus = widest(model.changed, minus), age = widest(model.changed, age) }
  columns.numbers = 0
  for _, row in ipairs(model.changed) do
    columns.numbers = math.max(columns.numbers, card.width(numbers(row, columns)))
  end
  local entries = {}
  for _, row in ipairs(model.changed) do
    local right = right_of(row, columns)
    if card.room(width, right) - 2 < NAME_ROOM then
      right = {}
    end
    table.insert(
      entries,
      { label = row.label, row = row, left = left_of(row, options, card.room(width, right)), right = right }
    )
  end
  return { title = "Work in progress", summary = summary(model.work), entries = entries }
end

return M
