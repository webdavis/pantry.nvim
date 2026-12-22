local badge = require("pantry.ansible.results.present.badge")
local style = require("pantry.ansible.present.style")
local text = require("pantry.ansible.present.text")

local M = {}

local HOST_WIDTH, STATUS_WIDTH, TIME_WIDTH = 10, 12, 5
local PREVIEW_LINES = 3

local clean = function(value)
  if value == nil or value == "" then
    return nil
  end
  local line = type(value) == "string" and value or vim.inspect(value)
  return (line:gsub("\27%[[%d;?]*[%a@`]", ""):gsub("\r", ""):gsub("[%z\1-\8\11-\31\127]", ""))
end

M.message = function(result)
  local parts = vim.tbl_filter(function(part)
    return part ~= nil
  end, { clean(result.msg), clean(result.stderr) })
  return #parts > 0 and vim.split(table.concat(parts, "\n"), "\n", { plain = true }) or {}
end

local pad = function(value, width)
  return value .. (" "):rep(width - text.width(value))
end

local wrap = function(line, width)
  local lines, current = {}, ""
  for char in line:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
    if text.width(current) >= width then
      local space = current:match("^.*() ")
      if space and space > 1 then
        lines[#lines + 1] = current:sub(1, space - 1)
        current = current:sub(space + 1)
      else
        lines[#lines + 1] = current
        current = ""
      end
    end
    current = current .. char
  end
  lines[#lines + 1] = current
  return lines
end

local status = function(result, check)
  return check and result.status == "changed" and "would change" or result.status
end

local title = function(card)
  local task = (clean(card.task) or ""):gsub("\n", " ")
  local runs = card.runs > 1 and (" · ran %d times"):format(card.runs) or ""
  return (" %s · %s%s "):format(card.title, task, runs)
end

local head = function(card, width)
  return { text.clip_chunks({ { " " .. card.source, style.DIM } }, width), "" }
end

local row = function(card, index, result, wide)
  local time = badge.time(result.duration) or ""
  local word = status(result, card.check)
  local chunks = {
    style.marker(index == card.selected),
    { pad(result.host, HOST_WIDTH) .. " ", index == card.selected and style.HEADING or nil },
    { word, style.status(result.status) },
    { (" "):rep(STATUS_WIDTH - text.width(word) + TIME_WIDTH - text.width(time)) .. time, style.DIM },
  }
  local first = M.message(result)[1]
  if wide and first then
    chunks[#chunks + 1] = { "   " .. first }
  end
  return chunks
end

-- The card's lines, the keys for its footer and its title.
M.lines = function(card, width, wide)
  local lines = head(card, width)
  for index, result in ipairs(card.results) do
    lines[#lines + 1] = text.clip_chunks(row(card, index, result, wide), width)
  end
  local first = M.message(card.results[card.selected])[1]
  if not wide and first then
    lines[#lines + 1] = ""
    local preview = wrap(first, width - 2)
    for index = 1, math.min(#preview, PREVIEW_LINES) do
      lines[#lines + 1] = " " .. preview[index]
    end
    if #preview > PREVIEW_LINES then
      lines[#lines] = lines[#lines] .. "…"
    end
  end
  local keys = { { "Enter", "detail" }, { "d", "diff" }, { "q", "close" } }
  if wide then
    table.insert(keys, 1, { "j/k", "host" })
  end
  return lines, style.legend(keys), title(card)
end

M.detail = function(card, width)
  local result = card.results[card.selected]
  local lines = head(card, width)
  lines[#lines + 1] = text.clip_chunks(row(vim.tbl_extend("force", card, { selected = 0 }), 1, result, false), width)
  lines[#lines + 1] = ""
  local message = M.message(result)
  if #message == 0 then
    message = { ("No message reported for %s."):format(result.host) }
  end
  for _, line in ipairs(message) do
    for _, part in ipairs(wrap(line, width - 2)) do
      lines[#lines + 1] = " " .. part
    end
  end
  return lines, style.legend({ { "d", "diff" }, { "q", "back" } }), title(card)
end

M.no_diff = function(result)
  return ("ansible: no diff reported for %s."):format(result.host)
end

M.diff_labels = function(card, result, header)
  return {
    before = "before · " .. result.host .. (header and "/" .. vim.fs.basename(header) or ""),
    after = ("after · %s %s"):format(card.title:match("^#%d+"), card.check and "dry run" or "run"),
    legend = "[c/]c change  q back",
  }
end

return M
