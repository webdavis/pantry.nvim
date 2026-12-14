local fold = require("pantry.keytools.fold")
local row_fit = require("pantry.keytools.row_fit")

local M = {}

local FOLDER, MIN, MAX = "\u{f07b}", 30, 44

local without_owner = function(text)
  local name, rest = text:match("^(.-): (.*)$")
  local words = name and name:gsub(" %b()$", "", 1)
  if words and words:match("^%w[%w%-_ ]*$") and not words:find("  ") and name:sub(-1) ~= " " then
    return rest
  end
  return text
end

local owners_removed = function(rows)
  return vim.tbl_map(function(row)
    return row.desc and vim.tbl_extend("force", row, { desc = without_owner(row.desc) }) or row
  end, rows)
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
  local desc = row.desc or ""
  if row.kind == "mapping" then
    return { "  " .. desc, faded or "KeytoolsText" }
  end
  return {
    "  " .. FOLDER .. " " .. (row.desc and desc or row.count .. (row.count == 1 and " key" or " keys")),
    faded or "KeytoolsGroup",
  }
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

local key_of = function(row, label)
  return label(row.key) .. (row.folded and "…" or "")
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
        local key = key_of(row, look.label)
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
    rows = fold.rows(owners_removed(rows))
    local key_width = 0
    for _, row in ipairs(rows) do
      key_width = math.max(key_width, look.cells(key_of(row, look.label)))
    end
    local shown = { trail(keys, name, look.label), {} }
    for _, section in ipairs(only_section(rows) or sections) do
      vim.list_extend(shown, section_rows(rows, section, key_width, look))
    end
    vim.list_extend(shown, { {}, legend(look.label) })
    local width = MIN
    for _, row in ipairs(shown) do
      width = math.max(width, row_fit.width(row, look.cells) + 1)
    end
    width = math.min(width, MAX)
    return {
      rows = vim.tbl_map(function(row)
        return row_fit.cut(row, width - 1, look.cells)
      end, shown),
      width = width,
    }
  end

  return layout
end

return M
