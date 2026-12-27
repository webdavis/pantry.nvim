local strengths = require("pantry.keytools.core.popup.fades")
local row_fit = require("pantry.keytools.core.popup.row_fit")

local M = {}

local FOLDER = "\u{f07b}"
local DESC = 18

local beside_take = function(row, look)
  if not row.value or look.cells(row.desc or "") <= DESC then
    return row
  end
  return vim.tbl_extend("force", row, { desc = row_fit.cut({ { row.desc } }, DESC, look.cells)[1][1] })
end

local text_of = function(row, strength, gap, icons)
  local desc = row.desc or ""
  if row.kind ~= "mapping" then
    return {
      {
        gap .. FOLDER .. " " .. (row.desc and desc or row.count .. (row.count == 1 and " key" or " keys")),
        "KeytoolsGroup" .. strength,
      },
    }
  end
  if not icons then
    return { { gap .. desc, "KeytoolsText" .. strength } }
  end
  local icon = row.icon or { " " }
  return {
    { gap .. icon[1] .. " ", (icon[2] or "KeytoolsText") .. strength },
    { desc, "KeytoolsText" .. strength },
  }
end

M.key_of = function(row, label)
  local keys = row.folded or { row.key }
  return table.concat(vim.tbl_map(label, { unpack(keys) }), keys.range and "-" or "")
end

local sections = {
  { group = "most" },
  { group = "rarely", title = "rarely used", strength = "Rarely" },
  { group = "never", title = "not used yet", strength = "Never" },
  { group = "nothing", title = "nothing here", strength = "Nothing" },
}

local group_of = function(row, look)
  return row.part or row.object and not row.value and "nothing" or look.groups ~= false and row.group or "most"
end

local parts = {
  { group = "file", title = "this file", by_use = true },
  { group = "yours", title = "yours", by_use = true },
  { group = "neovim", title = "neovim", by_use = true },
}
local FADES = { most = "", rarely = "Rarely", never = "Never" }

local value_of = function(row, desc_width, strength, look)
  local value = type(row.value) == "number" and row.value .. " lines" or row.value
  local gap = desc_width > 0 and desc_width - look.cells(row.desc or "") + 2 or 0
  return { (" "):rep(gap) .. value, "KeytoolsTaken" .. strength }
end

local section_rows = function(rows, section, widths, look, fades)
  local shown, sources = {}, {}
  for _, row in ipairs(rows) do
    if group_of(row, look) == section.group then
      local by_use = section.by_use or look.groups == false and section.group == "most"
      local strength = fades and by_use and FADES[row.group or "most"] or section.strength or ""
      local key = M.key_of(row, look.label)
      local start = 1 + widths.key - look.cells(key)
      local shown_row = {
        { (" "):rep(math.max(0, start)) },
        { key, "KeytoolsKey" .. strength },
      }
      local gap = (" "):rep(math.max(1, math.min(2, 2 + start)))
      vim.list_extend(shown_row, text_of(row, strength, gap, widths.icons))
      shown_row[#shown_row + 1] = row.value and value_of(row, widths.desc, strength, look) or nil
      shown[#shown + 1] = shown_row
      sources[#sources + 1] = row
    end
  end
  if section.title and #shown > 0 then
    local title = {
      { " " },
      { "── ", "KeytoolsRule" },
      { section.title, "KeytoolsTitle" .. (strengths.titles[section.strength] and section.strength or "") },
      { " ──", "KeytoolsRule" },
    }
    table.insert(shown, 1, title)
    table.insert(shown, 1, {})
    table.insert(sources, 1, false)
    table.insert(sources, 1, false)
  end
  return shown, sources
end

local only_section = function(rows, look)
  local group = rows[1] and group_of(rows[1], look)
  for _, row in ipairs(rows) do
    if group_of(row, look) ~= group then
      return nil
    end
  end
  return group and { { group = group } }
end

M.of = function(rows, look)
  rows = vim.tbl_map(function(row)
    return beside_take(row, look)
  end, rows)
  local widths = { key = 0, desc = 0 }
  for _, row in ipairs(rows) do
    local size = look.cells(M.key_of(row, look.label))
    widths.key = size <= 2 and math.max(widths.key, size) or widths.key
    widths.desc = row.value and math.max(widths.desc, look.cells(row.desc or "")) or widths.desc
    widths.icons = widths.icons or row.icon ~= nil
  end
  local fades = vim.iter(rows):any(function(row)
    return (row.group or "most") ~= (rows[1].group or "most")
  end)
  local shown, sources = {}, {}
  for _, section in ipairs(only_section(rows, look) or rows[1] and rows[1].part and parts or sections) do
    local lines, rows_of_lines = section_rows(rows, section, widths, look, fades)
    vim.list_extend(shown, lines)
    vim.list_extend(sources, rows_of_lines)
  end
  if shown[1] and #shown[1] == 0 then
    table.remove(shown, 1)
    table.remove(sources, 1)
  end
  return shown, sources
end

return M
