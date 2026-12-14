local badge = require("pantry.ansible.results.present.badge")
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

local head = function(card, width, margin)
  local task = (clean(card.task) or ""):gsub("\n", " ")
  local runs = card.runs > 1 and ("   ran %d times"):format(card.runs) or ""
  return {
    text.clip(margin .. card.title .. "   " .. task .. runs, width),
    text.clip(margin .. card.source, width),
    "",
  }
end

local row = function(card, index, result, wide)
  local marker = index == card.selected and "> " or "  "
  local time = badge.time(result.duration) or ""
  local line = marker
    .. pad(result.host, HOST_WIDTH)
    .. " "
    .. pad(status(result, card.check), STATUS_WIDTH)
    .. (" "):rep(TIME_WIDTH - text.width(time))
    .. time
  local first = M.message(result)[1]
  return wide and first and line .. "   " .. first or line
end

M.lines = function(card, width, wide)
  local margin = wide and "  " or " "
  local lines = head(card, width, margin)
  for index, result in ipairs(card.results) do
    lines[#lines + 1] = text.clip(row(card, index, result, wide), width)
  end
  local first = M.message(card.results[card.selected])[1]
  if not wide and first then
    lines[#lines + 1] = ""
    local preview = wrap(first, width - 2)
    for index = 1, math.min(#preview, PREVIEW_LINES) do
      lines[#lines + 1] = margin .. preview[index]
    end
    if #preview > PREVIEW_LINES then
      lines[#lines] = lines[#lines] .. "…"
    end
  end
  local legend = wide and "j/k host   Enter detail   d diff   q close" or "j/k host  Enter detail  d diff  q close"
  return lines, text.clip(margin .. legend, width)
end

M.detail = function(card, width, wide)
  local margin = wide and "  " or " "
  local result = card.results[card.selected]
  local lines = head(card, width, margin)
  lines[#lines + 1] = text.clip(row(vim.tbl_extend("force", card, { selected = 0 }), 1, result, false), width)
  lines[#lines + 1] = ""
  local message = M.message(result)
  if #message == 0 then
    message = { ("No message reported for %s."):format(result.host) }
  end
  for _, line in ipairs(message) do
    for _, part in ipairs(wrap(line, width - 2)) do
      lines[#lines + 1] = margin .. part
    end
  end
  return lines, text.clip(margin .. (wide and "d diff   q back" or "d diff  q back"), width)
end

M.no_diff = function(result)
  return ("ansible: no diff reported for %s."):format(result.host)
end

M.diff_labels = function(card, result, header)
  return {
    before = "before · " .. result.host .. (header and "/" .. vim.fs.basename(header) or ""),
    after = ("after · %s %s"):format(card.title:match("^#%d+"), card.check and "dry run" or "run"),
    legend = "[c ]c  q back",
  }
end

return M
