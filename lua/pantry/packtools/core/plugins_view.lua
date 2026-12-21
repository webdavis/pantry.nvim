local M = {}

local attention = { missing = true, unlisted = true }

local sections = {
  {
    title = "needs attention",
    alpha = 1,
    colour = "err",
    icon = "err",
    holds = function(p)
      return attention[p.state]
    end,
  },
  {
    title = "loaded at startup",
    alpha = 1,
    colour = "ok",
    icon = "ok",
    holds = function(p)
      return p.loaded and p.when == "startup"
    end,
  },
  {
    title = "loaded later",
    alpha = 0.78,
    colour = "info",
    icon = "lazy",
    holds = function(p)
      return p.loaded
    end,
  },
  {
    title = "not loaded this session",
    alpha = 0.35,
    colour = "grey",
    icon = "dot",
    holds = function()
      return true
    end,
  },
}

local pad = function(text, width)
  return text .. (" "):rep(math.max(2, width - #text))
end
local mb = function(bytes)
  return ("%.1fM"):format(bytes / 1048576)
end

M.measures = function(times, sizes)
  local measures = { ms = {}, bytes = {} }
  for _, time in ipairs(times or {}) do
    measures.ms[time.plugin] = (measures.ms[time.plugin] or 0) + time.ms
  end
  for _, size in ipairs(sizes or {}) do
    measures.bytes[size.plugin] = size.bytes
  end
  return measures
end

local detail_of = function(plugin, measures)
  local ms = measures.ms[plugin.name]
  local when = attention[plugin.state] and plugin.state or (plugin.when or plugin.state or "")
  return (ms and ("%5.1f ms  "):format(ms) or "") .. when
end

local row_of = function(plugin, section, measures, cols)
  local bytes = measures.bytes[plugin.name]
  local chunks = { { pad(plugin.name, cols.name), "text", section.alpha } }
  if cols.size then
    chunks[#chunks + 1] = { bytes and pad(("%5s"):format(mb(bytes)), 7) or "", "grey", section.alpha }
  end
  if cols.rev then
    local rev = tostring(plugin.version or ""):gsub("^(%x%x%x%x%x%x%x)%x+$", "%1")
    chunks[#chunks + 1] = { pad(rev, 9), "faint", section.alpha }
  end
  chunks[#chunks + 1] = { detail_of(plugin, measures), section.colour, section.alpha }
  return {
    name = plugin.name,
    held = plugin.hold,
    icon = { section.icon, section.colour, section.alpha },
    chunks = chunks,
  }
end

-- Keeps the name and load time, then adds the revision and the size while the width holds them.
local columns = function(list, measures, width)
  if not width then
    return { name = 30, rev = true, size = true }
  end
  local name, detail = 0, 0
  for _, plugin in ipairs(list) do
    name, detail = math.max(name, #plugin.name), math.max(detail, #detail_of(plugin, measures))
  end
  local cols = { name = math.min(30, name + 2) }
  local need = 3 + cols.name + detail
  cols.rev = need + 9 <= width
  cols.size = need + 16 <= width
  return cols
end

M.rows = function(list, measures, width)
  measures = measures or M.measures()
  local rows, placed, cols = {}, {}, columns(list, measures, width)
  for _, section in ipairs(sections) do
    local mine = {}
    for _, plugin in ipairs(list) do
      if not placed[plugin.name] and section.holds(plugin) then
        placed[plugin.name], mine[#mine + 1] = true, row_of(plugin, section, measures, cols)
      end
    end
    if #mine > 0 then
      if #rows > 0 then
        rows[#rows + 1] = { chunks = {} }
      end
      rows[#rows + 1] = { section = section.title, alpha = section.alpha }
      vim.list_extend(rows, mine)
    end
  end
  return rows
end

M.header = function(list, measures)
  measures = measures or M.measures()
  local parts, startup = { #list .. " plugins" }, 0
  for _, plugin in ipairs(list) do
    startup = startup + (plugin.when == "startup" and measures.ms[plugin.name] or 0)
  end
  if measures.bytes.total then
    parts[#parts + 1] = mb(measures.bytes.total) .. " on disk"
  end
  if startup > 0 then
    parts[#parts + 1] = ("startup %.1f ms"):format(startup)
  end
  return table.concat(parts, "  ·  ")
end

M.legend = {
  { "u", "update" },
  { "K", "log" },
  { "r", "restore" },
  { "x", "delete" },
  { "gx", "github" },
  { "gf", "setup" },
  { "]v", "views" },
  { "q", "close" },
}

return M
