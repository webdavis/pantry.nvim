local M = {}

local nr, cells = vim.fn.nr2char, vim.fn.strdisplaywidth
local ICONS = {
  err = nr(0xf00d),
  ok = nr(0xf00c),
  info = nr(0xf05a),
  warn = nr(0xf071),
  lock = nr(0xf023),
  bolt = nr(0xf0e7),
  up = nr(0xf062),
  lazy = nr(0xf0e7c),
  dot = nr(0xf444),
}
local GROUPS = { text = "NormalFloat", faint = "NonText", grey = "Comment", ok = "DiagnosticOk", rule = "FloatBorder" }
GROUPS.err, GROUPS.info, GROUPS.warn = "DiagnosticError", "DiagnosticInfo", "DiagnosticWarn"

local colour_of = function(name, key, fallback)
  return vim.api.nvim_get_hl(0, { name = name, link = false })[key] or fallback
end

local blend = function(fg, bg, alpha)
  local mix = function(s)
    return math.floor(math.floor(fg / s) % 256 * alpha + math.floor(bg / s) % 256 * (1 - alpha) + 0.5) * s
  end
  return mix(65536) + mix(256) + mix(1)
end

-- Fades a colour toward the float's background, so a faded section keeps its hue.
M.group = function(colour, alpha, style)
  style = style or ""
  local name = ("Packtools_%s_%d_%s"):format(colour, math.floor((alpha or 1) * 100 + 0.5), style)
  local bg = colour_of("NormalFloat", "bg", colour_of("Normal", "bg", 0x14161b))
  local fg = colour_of(GROUPS[colour], "fg", colour_of("Normal", "fg", 0xe0e2ea))
  vim.api.nvim_set_hl(0, name, {
    fg = blend(fg, bg, alpha or 1),
    bold = style:find("b") ~= nil,
    italic = style:find("i") ~= nil,
  })
  return name
end

local width_of = function(chunks)
  local n = 0
  for _, chunk in ipairs(chunks) do
    n = n + cells(chunk[1])
  end
  return n
end

-- Cuts the chunks so a `…` sits in the last cell when they are wider than `width`.
local cut = function(chunks, width)
  if width_of(chunks) <= width then
    return chunks
  end
  local out, used = {}, 0
  for _, chunk in ipairs(chunks) do
    local text, room = chunk[1], width - 1 - used
    if cells(text) > room then
      while cells(text) > room do
        text = vim.fn.strcharpart(text, 0, vim.fn.strchars(text) - 1)
      end
      out[#out + 1] = { text .. "…", chunk[2], chunk[3], chunk[4] }
      return out
    end
    out[#out + 1], used = chunk, used + cells(text)
  end
  return out
end

M.line = function(chunks, width)
  local text, marks = "", {}
  for _, chunk in ipairs(cut(chunks, width)) do
    marks[#marks + 1] = { #text, #text + #chunk[1], M.group(chunk[2], chunk[3], chunk[4]) }
    text = text .. chunk[1]
  end
  return { text = text, marks = marks }
end

-- Gives the lines of the rows and, line by line, the row each line acts on.
M.lines = function(rows, width)
  local lines, acting = {}, {}
  local add = function(chunks, row)
    lines[#lines + 1], acting[#lines + 1] = M.line(chunks, width), row
  end
  for _, row in ipairs(rows) do
    if row.section then
      local faded = row.alpha < 0.78 and 0.55 or 1
      add({ { "── ", "rule", 0.4 }, { row.section, "text", faded, "bi" }, { " ──", "rule", 0.4 } }, row)
    else
      local chunks = vim.list_extend({}, row.chunks)
      if row.icon then
        table.insert(chunks, 1, { ICONS[row.icon[1]] .. "  ", row.icon[2], row.icon[3] })
      end
      local note = row.note and { "  " .. row.note[1], row.note[2], row.note[3] }
      if note and width_of(chunks) + cells(note[1]) <= width then
        chunks[#chunks + 1], note = note, nil
      end
      add(chunks, row)
      if note then
        add({ { "    " .. row.note[1], row.note[2], row.note[3] * 0.78 } }, row)
      end
    end
  end
  return lines, acting
end

return M
