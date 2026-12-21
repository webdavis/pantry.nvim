local width = require("pantry.helptools.core.readme_page.width")

local M = {}

M.slug = function(text)
  local words = vim.split(text:lower():gsub("[^%w%s%-]", ""), "[%s%-]+", { trimempty = true })
  return table.concat(words, "-")
end

local tagged = function(plugin, text, taken)
  if text:lower() == plugin:lower() then
    return { text }
  end
  local slug = M.slug(text)
  taken[slug] = (taken[slug] or 0) + 1
  local suffix = taken[slug] > 1 and "-" .. taken[slug] or ""
  local tag = ("*%s-%s%s*"):format(plugin, slug, suffix)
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
