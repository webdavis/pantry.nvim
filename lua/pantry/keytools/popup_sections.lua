local M = {}

local FOLDER = "\u{f07b}"

local text_of = function(row, strength, gap)
  local desc = row.desc or ""
  if row.kind == "mapping" then
    return { gap .. desc, "KeytoolsText" .. strength }
  end
  return {
    gap .. FOLDER .. " " .. (row.desc and desc or row.count .. (row.count == 1 and " key" or " keys")),
    "KeytoolsGroup" .. strength,
  }
end

M.key_of = function(row, label)
  local keys = row.folded or { row.key }
  return table.concat(vim.tbl_map(label, { unpack(keys) }), keys.range and "-" or "")
end

local sections = {
  { group = "most" },
  { group = "rarely", title = "RARELY USED", strength = "78" },
  { group = "never", title = "NOT USED YET", strength = "50" },
}

local section_rows = function(rows, section, key_width, look)
  local shown = {}
  for _, groups in ipairs({ false, true }) do
    for _, row in ipairs(rows) do
      if (row.group or "most") == section.group and (row.kind ~= "mapping") == groups then
        local key = M.key_of(row, look.label)
        local start = 1 + key_width - look.cells(key)
        shown[#shown + 1] = {
          { (" "):rep(math.max(0, start)) },
          { key, "KeytoolsKey" .. (section.strength or "") },
          text_of(row, section.strength or "", (" "):rep(math.max(1, math.min(2, 2 + start)))),
        }
      end
    end
  end
  if section.title and #shown > 0 then
    local title =
      { { " " }, { "── ", "KeytoolsRule" }, { section.title, "KeytoolsTitle" }, { " ──", "KeytoolsRule" } }
    table.insert(shown, 1, title)
    table.insert(shown, 1, {})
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

M.of = function(rows, look)
  local key_width = 0
  for _, row in ipairs(rows) do
    local size = look.cells(M.key_of(row, look.label))
    key_width = size <= 2 and math.max(key_width, size) or key_width
  end
  local shown = {}
  for _, section in ipairs(only_section(rows) or sections) do
    vim.list_extend(shown, section_rows(rows, section, key_width, look))
  end
  return shown
end

return M
