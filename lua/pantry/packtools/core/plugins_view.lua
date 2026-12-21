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

local row_of = function(plugin, section)
  local detail = attention[plugin.state] and plugin.state or (plugin.when or plugin.state or "")
  return {
    name = plugin.name,
    held = plugin.hold,
    icon = { section.icon, section.colour, section.alpha },
    chunks = {
      { pad(plugin.name, 30), "text", section.alpha },
      { pad(tostring(plugin.version or ""):gsub("^(%x%x%x%x%x%x%x)%x+$", "%1"), 9), "faint", section.alpha },
      { detail, section.colour, section.alpha },
    },
  }
end

M.rows = function(list)
  local rows, placed = {}, {}
  for _, section in ipairs(sections) do
    local mine = {}
    for _, plugin in ipairs(list) do
      if not placed[plugin.name] and section.holds(plugin) then
        placed[plugin.name], mine[#mine + 1] = true, row_of(plugin, section)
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

M.header = function(list)
  return #list .. " plugins"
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

M.legend_lines = function(items, width)
  local lines, line = {}, ""
  for _, item in ipairs(items) do
    local label = item[1] .. " " .. item[2]
    if line ~= "" and #line + 3 + #label > width then
      lines[#lines + 1], line = line, ""
    end
    line = line == "" and label or line .. "   " .. label
  end
  lines[#lines + 1] = line
  return lines
end

return M
