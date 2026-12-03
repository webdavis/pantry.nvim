local card = require("pantry.foyer.card")
local fit = require("pantry.foyer.fit")
local header = require("pantry.foyer.header")
local keyrow = require("pantry.foyer.keyrow")
local recent = require("pantry.foyer.cards.recent")
local tasks = require("pantry.foyer.cards.tasks")
local work = require("pantry.foyer.cards.work")

local M = {}

local hint = function(model)
  local count = #model.changed + #model.tasks + #model.recent
  local parts = {}
  if count > 0 then
    table.insert(parts, count == 1 and "↵ / 1 open" or ("↵ / 1–%d open"):format(count))
  end
  if #model.pins > 0 then
    table.insert(parts, "letters open project files")
  end
  table.insert(parts, "q close")
  return table.concat(parts, " · ")
end

local block = function(model, options, width)
  local lines = {}
  local add = function(segment_lists)
    for _, segments in ipairs(segment_lists) do
      table.insert(lines, { segments = fit.segments(segments, width) })
    end
  end
  add(header.lines(model.header, width))
  for _, kind in ipairs({ work, tasks, recent }) do
    local drawn = kind.card(model, options, width)
    if drawn then
      add({ {} })
      vim.list_extend(lines, card.draw(drawn, width))
    end
  end
  for _, row in ipairs({ keyrow.pins(model.pins, model.header.path, width), keyrow.actions(model.actions, width) }) do
    if #row > 0 then
      add({ {} })
      add(row)
    end
  end
  if options.hint then
    add({ {}, { { "  " }, { hint(model), "PantryFoyerHint" } } })
  end
  return lines
end

M.draw = function(model, options, window)
  local width = math.min(options.width, window.width)
  local left = string.rep(" ", math.floor((window.width - width) / 2))
  local lines = block(model, options, width)
  local top = math.max(0, math.floor((window.height - #lines) / 2))
  local drawn = { lines = {}, highlights = {}, rows = {} }
  for _ = 1, top do
    table.insert(drawn.lines, "")
  end
  for _, line in ipairs(lines) do
    local text = #line.segments > 0 and left or ""
    local placed = { line = #drawn.lines + 1, row = line.row }
    for _, segment in ipairs(line.segments) do
      local piece, group = segment[1], segment[2]
      if group and piece ~= "" then
        table.insert(drawn.highlights, { line = #drawn.lines, from = #text, to = #text + #piece, group = group })
      end
      if segment.mark then
        placed[segment.mark] = { from = #text, to = #text + #piece }
      end
      text = text .. piece
    end
    if line.row then
      placed.interior = { from = placed.bar.from, to = #text - #"│" }
      table.insert(drawn.rows, placed)
    end
    table.insert(drawn.lines, text)
  end
  local first = drawn.rows[1]
  drawn.cursor = first and { first.line, first.key.from + 1 } or { top + 1, #left }
  return drawn
end

return M
