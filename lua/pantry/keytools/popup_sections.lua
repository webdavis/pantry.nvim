local M = {}

local FOLDER = "\u{f07b}"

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

M.key_of = function(row, label)
  return label(row.key) .. (row.folded and "…" or "")
end

local sections = {
  { group = "most" },
  { group = "rarely", title = "RARELY USED", faded = "KeytoolsRare" },
  { group = "never", title = "NOT USED YET", faded = "KeytoolsFaint" },
}

local section_rows = function(rows, section, key_width, look)
  local shown = {}
  for _, groups in ipairs({ false, true }) do
    for _, row in ipairs(rows) do
      if (row.group or "most") == section.group and (row.kind ~= "mapping") == groups then
        local key = M.key_of(row, look.label)
        shown[#shown + 1] = {
          { " " .. (" "):rep(key_width - look.cells(key)) },
          { key, section.faded or "KeytoolsKey" },
          text_of(row, section.faded),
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
    key_width = math.max(key_width, look.cells(M.key_of(row, look.label)))
  end
  local shown = {}
  for _, section in ipairs(only_section(rows) or sections) do
    vim.list_extend(shown, section_rows(rows, section, key_width, look))
  end
  return shown
end

return M
