local fit = require("pantry.foyer.fit")

local M = {}

M.minimum_width = 8

local cells = vim.fn.strdisplaywidth

M.width = function(segments)
  local total = 0
  for _, segment in ipairs(segments) do
    total = total + cells(segment[1])
  end
  return total
end

M.widest = function(rows, text_of)
  local width = 0
  for _, row in ipairs(rows) do
    width = math.max(width, cells(text_of(row)))
  end
  return width
end

M.pad_left = function(text, width)
  return string.rep(" ", width - cells(text)) .. text
end

M.pad_right = function(text, width)
  return text .. string.rep(" ", width - cells(text))
end

M.keycap = function(label)
  return { " " .. label .. " ", "PantryFoyerKey", mark = "key" }
end

M.room = function(width, right)
  local gap = #right > 0 and 1 or 0
  return width - M.minimum_width - M.width(right) - gap
end

local top = function(card, width)
  local title = fit.right(card.title, width - 5)
  local summary = card.summary
  if summary and cells("╭─ " .. title .. "  " .. summary .. " ─╮") > width then
    summary = nil
  end
  local head = "╭─ " .. title .. " "
  if not summary then
    return {
      segments = {
        { "╭─ ", "PantryFoyerBorder" },
        { title, "PantryFoyerTitle" },
        { " " .. string.rep("─", width - cells(head) - 1) .. "╮", "PantryFoyerBorder" },
      },
    }
  end
  local tail = " " .. summary .. " ─╮"
  return {
    segments = {
      { "╭─ ", "PantryFoyerBorder" },
      { title, "PantryFoyerTitle" },
      { " " .. string.rep("─", width - cells(head .. tail)) .. " ", "PantryFoyerBorder" },
      { summary, "PantryFoyerSummary" },
      { " ─╮", "PantryFoyerBorder" },
    },
  }
end

local row = function(entry, width)
  local segments = { { "│", "PantryFoyerBorder" }, { "     " } }
  if entry.label then
    segments = { { "│", "PantryFoyerBorder" }, { " ", mark = "bar" }, M.keycap(entry.label), { " " } }
  end
  local avail = width - M.minimum_width
  local right = entry.right or {}
  if M.width(entry.left) + M.width(right) + (#right > 0 and 1 or 0) > avail then
    right = {}
  end
  local left = fit.segments(entry.left, avail)
  vim.list_extend(segments, left)
  local pad = avail - M.width(left) - M.width(right)
  table.insert(segments, { string.rep(" ", math.max(0, pad)) })
  vim.list_extend(segments, right)
  vim.list_extend(segments, { { " " }, { "│", "PantryFoyerBorder" } })
  return { segments = segments, row = entry.row }
end

M.draw = function(card, width)
  local lines = { top(card, width) }
  for _, entry in ipairs(card.entries) do
    table.insert(lines, row(entry, width))
  end
  table.insert(lines, { segments = { { "╰" .. string.rep("─", width - 2) .. "╯", "PantryFoyerBorder" } } })
  return lines
end

return M
