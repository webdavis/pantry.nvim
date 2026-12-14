local M = {}

local FOLDER, MIN = "\u{f07b}", 30

local cells = function(text)
  return #text:gsub("[\128-\191]", "")
end

local row_cells = function(row)
  local total = 0
  for _, chunk in ipairs(row) do
    total = total + cells(chunk[1])
  end
  return total
end

local trail = function(keys, name)
  local chunks = { { " " } }
  for index, key in ipairs(keys) do
    if index > 1 then
      chunks[#chunks + 1] = { " › ", "KeytoolsFaint" }
    end
    chunks[#chunks + 1] = { key, "KeytoolsKey" }
  end
  if name then
    chunks[#chunks + 1] = { "   ", "KeytoolsFaint" }
    chunks[#chunks + 1] = { name, "KeytoolsGroup" }
  end
  return chunks
end

local text_of = function(row, faded)
  local desc = (row.desc or ""):gsub("^[^:]+: ", "")
  if row.kind == "mapping" then
    return { "  " .. desc, faded or "KeytoolsText" }
  end
  return { "  " .. FOLDER .. " " .. (row.desc and desc or row.count .. " keys"), faded or "KeytoolsGroup" }
end

local legend = {
  { " " },
  { "esc", "KeytoolsRare" },
  { " close   ", "KeytoolsFaint" },
  { "backspace", "KeytoolsRare" },
  { " back", "KeytoolsFaint" },
}

local sections = {
  { group = "most" },
  { group = "rarely", title = "rarely", faded = "KeytoolsRare" },
  { group = "never", title = "never", faded = "KeytoolsFaint" },
}

local section_rows = function(rows, section, key_width)
  local shown = {}
  for _, groups in ipairs({ false, true }) do
    for _, row in ipairs(rows) do
      if (row.group or "most") == section.group and (row.kind ~= "mapping") == groups then
        shown[#shown + 1] = {
          { " " .. (" "):rep(key_width - cells(row.key)) },
          { row.key, section.faded or "KeytoolsKey" },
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

M.of = function(rows, keys, name)
  local key_width = 0
  for _, row in ipairs(rows) do
    key_width = math.max(key_width, cells(row.key))
  end
  local shown = { trail(keys, name), {} }
  for _, section in ipairs(sections) do
    vim.list_extend(shown, section_rows(rows, section, key_width))
  end
  vim.list_extend(shown, { {}, legend })
  local width = MIN
  for _, row in ipairs(shown) do
    width = math.max(width, row_cells(row) + 1)
  end
  return { rows = shown, width = width }
end

return M
