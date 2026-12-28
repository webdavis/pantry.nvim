local cut = require("pantry.cut")
local fit = require("pantry.foyer.fit")
local rows = require("pantry.foyer.rows")

local M = {}

local TITLE, CONTEXT = "PantryFoyerTitle", "PantryFoyerContext"
local MARGIN = 3
local FOOTER = "q close   Enter open   j/k select"

local cells = vim.api.nvim_strwidth

local width_of = function(segments)
  local total = 0
  for _, segment in ipairs(segments) do
    total = total + cells(segment[1])
  end
  return total
end

local beside = function(left, right, room)
  local whole = left(math.huge)
  local used = width_of(whole)
  if right and used + 2 + cells(right) <= room then
    return vim.list_extend(whole, { { string.rep(" ", room - used - cells(right)) }, { right, CONTEXT } })
  end
  return left(room)
end

local counts = function(row)
  local parts = {}
  if (row.added or 0) > 0 then
    table.insert(parts, "+" .. row.added)
  end
  if (row.removed or 0) > 0 then
    table.insert(parts, "−" .. row.removed)
  end
  return #parts > 0 and table.concat(parts, " ") or nil
end

local path_segments = function(row, options, room, group)
  local glyph, glyph_group = (options.icon or function() end)(row.path)
  local icon = glyph and { { glyph .. " ", glyph_group } } or {}
  return vim.list_extend(icon, { { fit.path(row.text, room - width_of(icon)), group } })
end

local content = function(row, options, room)
  local group = row.target == nil and CONTEXT or nil
  if row.status then
    return beside(function(space)
      return vim.list_extend({ { row.status .. "  ", group } }, path_segments(row, options, space - 3, group))
    end, counts(row), room)
  elseif row.path then
    return path_segments(row, options, room, group)
  end
  return beside(function(space)
    return { { cut.right(row.text, space), group } }
  end, row.right, room)
end

local title = function(section, shown)
  local segments = { { section.title, TITLE } }
  if shown < #section.rows then
    table.insert(segments, { (" (%d of %d)"):format(shown, #section.rows), CONTEXT })
  elseif section.counted then
    table.insert(segments, { (" (%d)"):format(#section.rows), CONTEXT })
  end
  if section.context then
    table.insert(segments, { "  " .. section.context, CONTEXT })
  end
  return segments
end

local header = function(model)
  local segments = { { model.header.folder, TITLE } }
  if model.header.branch then
    table.insert(segments, { "   " })
    table.insert(segments, { model.header.branch, CONTEXT })
  end
  return segments
end

local digit_targets = function(sections, shown)
  local targets = {}
  for index, section in ipairs(sections) do
    for _, row in ipairs(vim.list_slice(section.rows, 1, shown[index])) do
      if row.target and not row.key then
        table.insert(targets, row.target)
      end
    end
  end
  return targets
end

local block = function(model, options, plan, keys, width)
  local lines = {}
  local add = function(segments, row)
    table.insert(lines, { segments = fit.segments(segments, width), row = row })
  end
  local gap = function()
    if plan.gaps then
      add({})
    end
  end
  gap()
  add(header(model))
  gap()
  for index, section in ipairs(model.sections) do
    local shown = plan.shown[index]
    if index > 1 then
      add({})
    end
    add(title(section, shown))
    for _, row in ipairs(vim.list_slice(section.rows, 1, shown)) do
      local key = row.key or (row.target and keys[row.target]) or " "
      add(vim.list_extend({ { key }, { "  " } }, content(row, options, width - 3)), row.target and row)
    end
    if shown < #section.rows then
      local more = { target = "more " .. section.title, more = section.title, next = section.rows[shown + 1].target }
      add({ { "   " }, { (#section.rows - shown) .. " more", CONTEXT } }, more)
    end
  end
  if options.hint then
    gap()
    add({})
  end
  return lines
end

M.draw = function(model, options, window, plan, assigned)
  local width = math.max(1, math.min(options.width, window.width - 2 * MARGIN))
  local left = string.rep(" ", math.floor((window.width - width) / 2))
  local keys = rows.assign(assigned, digit_targets(model.sections, plan.shown))
  local drawn = { lines = {}, highlights = {}, rows = {}, keys = keys }
  for _, line in ipairs(block(model, options, plan, keys, width)) do
    local text = #line.segments > 0 and left or ""
    for _, segment in ipairs(line.segments) do
      local piece, group = segment[1], segment[2]
      if group and piece ~= "" then
        table.insert(drawn.highlights, { line = #drawn.lines, from = #text, to = #text + #piece, group = group })
      end
      text = text .. piece
    end
    if line.row then
      local key = line.row.key or keys[line.row.target]
      table.insert(drawn.rows, { line = #drawn.lines + 1, col = #left, to = #left + width, key = key, row = line.row })
    end
    table.insert(drawn.lines, text)
  end
  if options.hint then
    drawn.footer = { line = #drawn.lines, col = #left, width = width, text = cut.right(FOOTER, width) }
  end
  return drawn
end

return M
