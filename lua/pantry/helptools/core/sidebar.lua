-- shortcut: counts characters as cells, wrong for wide glyphs; switch when the pane draws icons.
local cells = function(chunks)
  local n = 0
  for _, chunk in ipairs(chunks) do
    n = n + select(2, chunk[1]:gsub("[^\128-\191]", ""))
  end
  return n
end

local spread = function(left, right, width)
  local room = width - cells(right) - 2
  while cells(left) > room and #left > 0 do
    local last = left[#left]
    local text = last[1]:gsub("…$", ""):gsub("[%z\1-\127\194-\244][\128-\191]*$", "")
    left[#left] = text ~= "" and { text .. "…", last[2] } or nil
  end
  local gap = width - cells(left) - cells(right)
  return vim.list_extend(vim.list_extend(left, { { (" "):rep(gap) } }), right)
end

local bar = function(on)
  return { on and "▌" or " ", "HelptoolsBar" }
end

local title = function(rows, text)
  rows[#rows + 1] = { chunks = {} }
  rows[#rows + 1] =
    { chunks = { { "── ", "HelptoolsRule" }, { text, "HelptoolsTitle" }, { " ──", "HelptoolsRule" } } }
end

local pin_rows = function(rows, view, here)
  for _, pin in ipairs(view.pins) do
    local on = here and pin.tag == here.tag
    rows[#rows + 1] = {
      tag = pin.tag,
      chunks = spread(
        { bar(on), { " " .. pin.title, on and "HelptoolsHere" or nil } },
        { { pin.plugin, "Comment" } },
        view.width
      ),
    }
  end
end

local group_rows = function(rows, view, section, current)
  for i, group in ipairs(section.groups) do
    local branch = i == #section.groups and "   └╴" or "   ├╴"
    rows[#rows + 1] = {
      group = i,
      line = group.line,
      chunks = spread({
        bar(group == current),
        { branch, "HelptoolsRule" },
        { group.name, group == current and "HelptoolsHere" or nil },
      }, { { tostring(group.count), "Comment" } }, view.width),
    }
  end
end

local outline_rows = function(rows, view, here, current)
  for _, section in ipairs(view.sections) do
    local open = section == here
    rows[#rows + 1] = {
      line = section.line,
      chunks = spread({
        bar(open and not current),
        { open and " ▾ " or " ▸ ", "Comment" },
        { section.title, open and "HelptoolsHere" or nil },
      }, { { section.count > 0 and tostring(section.count) or "", "Comment" } }, view.width),
    }
    if open then
      group_rows(rows, view, section, current)
    end
  end
end

local empty = function(rows, from, text)
  if #rows == from then
    rows[#rows + 1] = { chunks = { { "  " .. text, "Comment" } } }
  end
end

return function(view)
  local here, current = require("pantry.helptools.core.outline").at(view.sections, view.line)
  local rows = { { chunks = { { view.page, "HelptoolsTitle" } } } }
  title(rows, "pins")
  pin_rows(rows, view, here)
  empty(rows, 3, "no pins")
  title(rows, "outline")
  local from = #rows
  outline_rows(rows, view, here, current)
  empty(rows, from, "no headings")
  if view.legend then
    local mid = current and vim.iter(ipairs(here.groups)):find(function(_, group)
      return group == current
    end) or 1
    local foot = #view.legend + 1 + (view.at and 1 or 0)
    while #rows > view.height - foot do
      local cut, far = nil, -1
      for i, row in ipairs(rows) do
        if row.group and math.abs(row.group - mid) >= far then
          cut, far = i, math.abs(row.group - mid)
        end
      end
      if not cut then
        break
      end
      table.remove(rows, cut)
    end
    while #rows < view.height - foot do
      rows[#rows + 1] = { chunks = {} }
    end
    rows[#rows + 1] = { chunks = { { ("─"):rep(view.width), "HelptoolsRule" } } }
    if view.at then
      rows[#rows + 1] = { chunks = { { view.at.kind, "Comment" }, { "  " .. (view.at.name or ""), "HelptoolsHere" } } }
    end
    for _, chunks in ipairs(view.legend) do
      rows[#rows + 1] = { chunks = chunks }
    end
  end
  return rows
end
