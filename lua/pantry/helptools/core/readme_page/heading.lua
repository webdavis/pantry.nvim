local blocks = require("pantry.helptools.core.readme_page.blocks")
local width = require("pantry.helptools.core.readme_page.width")

local M = {}

M.slug = function(text)
  local words = vim.split(text:lower():gsub("[^%w%s%-]", ""), "[%s%-]+", { trimempty = true })
  return table.concat(words, "-")
end

local numbered = function(slug, taken)
  taken[slug] = (taken[slug] or 0) + 1
  return taken[slug] > 1 and slug .. "-" .. taken[slug] - 1 or slug
end

local is_title = function(plugin, text)
  return text:lower() == plugin:lower()
end

M.tags = function(plugin, lines)
  local taken, tags, fenced, comments = {}, {}, false, { commenting = false }
  for _, line in ipairs(lines) do
    fenced = fenced ~= (line:match("^%s*```") ~= nil)
    local text = not fenced and blocks.uncommented(line, comments):match("^#+%s+(.-)%s*$")
    if text and not is_title(plugin, text) then
      tags[numbered(M.slug(text), taken)] = true
    end
  end
  return tags
end

local tagged = function(plugin, text, taken)
  if is_title(plugin, text) then
    return { text }
  end
  local tag = ("*%s-%s*"):format(plugin, numbered(M.slug(text), taken))
  local gap = width.columns - width.of(text) - width.of(tag)
  if gap < 1 then
    return { (" "):rep(width.columns - width.of(tag)) .. tag, text }
  end
  return { text .. (" "):rep(gap) .. tag }
end

M.lines = function(plugin, marks, text, taken)
  local heading = tagged(plugin, text, taken)
  if #marks <= 2 then
    table.insert(heading, 1, ("="):rep(width.columns))
  end
  return heading
end

return M
