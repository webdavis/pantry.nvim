local card = require("pantry.foyer.card")
local fit = require("pantry.foyer.fit")

local M = {}

local cells = vim.fn.strdisplaywidth

local chip = function(row)
  return row.due and (" " .. row.due .. " ") or ""
end

local priority = function(row)
  return type(row.priority) == "number" and ("P" .. row.priority) or row.priority or ""
end

local widest = function(rows, text_of)
  local width = 0
  for _, row in ipairs(rows) do
    width = math.max(width, cells(text_of(row)))
  end
  return width
end

local pad_left = function(text, width)
  return string.rep(" ", width - cells(text)) .. text
end

local right_of = function(row, columns)
  local right = {}
  if columns.due > 0 then
    vim.list_extend(right, { { string.rep(" ", columns.due - cells(chip(row))) }, { chip(row), "PantryFoyerDue" } })
  end
  if columns.priority > 0 then
    vim.list_extend(
      right,
      { { columns.due > 0 and "  " or "" }, { pad_left(priority(row), columns.priority), "PantryFoyerPriority" } }
    )
  end
  return right
end

M.card = function(model, options, width)
  local source = model.source
  if not source or (source.open == 0 and not source.problem) then
    return nil
  end
  local columns = { due = widest(model.tasks, chip), priority = widest(model.tasks, priority) }
  local entries = {}
  for _, row in ipairs(model.tasks) do
    local right = right_of(row, columns)
    if card.room(width, right) - 2 < 4 then
      right = {}
    end
    local text = fit.right(row.text, card.room(width, right) - 2)
    table.insert(
      entries,
      { label = row.label, row = row, left = { { "☐ ", "PantryFoyerCheckbox" }, { text } }, right = right }
    )
  end
  if source.problem then
    local problem = fit.right(source.problem, card.room(width, {}))
    return {
      title = source.title,
      summary = "from " .. source.name,
      entries = { { left = { { problem, "PantryFoyerProblem" } } } },
    }
  end
  return { title = source.title, summary = ("from %s · %d open"):format(source.name, source.open), entries = entries }
end

return M
