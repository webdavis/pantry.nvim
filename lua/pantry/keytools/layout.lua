local M = {}

local FOLDER, MIN, MAX = "\u{f07b}", 30, 44

local row_cells = function(row, cells)
  local total = 0
  for _, chunk in ipairs(row) do
    total = total + cells(chunk[1])
  end
  return total
end

local cut = function(row, room, cells)
  if row_cells(row, cells) <= room then
    return row
  end
  local kept = {}
  for _, chunk in ipairs(row) do
    local size = cells(chunk[1])
    if size >= room then
      local start, used = "", cells("…")
      for char in chunk[1]:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
        used = used + cells(char)
        if used > room then
          break
        end
        start = start .. char
      end
      kept[#kept + 1] = { start .. "…", chunk[2] }
      return kept
    end
    kept[#kept + 1] = chunk
    room = room - size
  end
end

local without_owner = function(text)
  return (text:gsub("^[^:]+: ", ""))
end

local trail = function(keys, name, label)
  local chunks = { { " " } }
  for index, key in ipairs(keys) do
    if index > 1 then
      chunks[#chunks + 1] = { " › ", "KeytoolsFaint" }
    end
    chunks[#chunks + 1] = { label(key), "KeytoolsKey" }
  end
  if name then
    chunks[#chunks + 1] = { "   ", "KeytoolsFaint" }
    chunks[#chunks + 1] = { without_owner(name), "KeytoolsGroup" }
  end
  return chunks
end

local text_of = function(row, faded)
  local desc = without_owner(row.desc or "")
  if row.kind == "mapping" then
    return { "  " .. desc, faded or "KeytoolsText" }
  end
  return { "  " .. FOLDER .. " " .. (row.desc and desc or row.count .. " keys"), faded or "KeytoolsGroup" }
end

local legend = function(label)
  local named = function(key, word)
    local shown = label(key)
    return shown == key and word or shown
  end
  return {
    { " " },
    { named("<Esc>", "esc"), "KeytoolsRare" },
    { " close   ", "KeytoolsFaint" },
    { named("<BS>", "backspace"), "KeytoolsRare" },
    { " back", "KeytoolsFaint" },
  }
end

local sections = {
  { group = "most" },
  { group = "rarely", title = "rarely", faded = "KeytoolsRare" },
  { group = "never", title = "never", faded = "KeytoolsFaint" },
}

local section_rows = function(rows, section, key_width, look)
  local shown = {}
  for _, groups in ipairs({ false, true }) do
    for _, row in ipairs(rows) do
      if (row.group or "most") == section.group and (row.kind ~= "mapping") == groups then
        local key = look.label(row.key)
        shown[#shown + 1] = {
          { " " .. (" "):rep(key_width - look.cells(key)) },
          { key, section.faded or "KeytoolsKey" },
          text_of(row, section.faded),
        }
      end
    end
  end
  if section.title and #shown > 0 then
    table.insert(shown, 1, { { " " }, { section.title, "KeytoolsTitle" } })
  end
  return shown
end

local only_section = function(rows)
  local group = rows[1] and (rows[1].group or "most")
  for _, row in ipairs(rows) do
    if (row.group or "most") ~= group then
      return nil
    end
  end
  return group and { { group = group } }
end

M.new = function(look)
  local layout = {}

  layout.of = function(rows, keys, name)
    local key_width = 0
    for _, row in ipairs(rows) do
      key_width = math.max(key_width, look.cells(look.label(row.key)))
    end
    local shown = { trail(keys, name, look.label), {} }
    for _, section in ipairs(only_section(rows) or sections) do
      vim.list_extend(shown, section_rows(rows, section, key_width, look))
    end
    vim.list_extend(shown, { {}, legend(look.label) })
    local width = MIN
    for _, row in ipairs(shown) do
      width = math.max(width, row_cells(row, look.cells) + 1)
    end
    width = math.min(width, MAX)
    return {
      rows = vim.tbl_map(function(row)
        return cut(row, width - 1, look.cells)
      end, shown),
      width = width,
    }
  end

  return layout
end

return M
