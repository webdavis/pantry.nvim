local blocks = require("pantry.helptools.core.readme_page.blocks")
local heading = require("pantry.helptools.core.readme_page.heading")
local inline = require("pantry.helptools.core.readme_page.inline")
local wrap = require("pantry.helptools.core.readme_page.wrap")
local width = require("pantry.helptools.core.readme_page.width")

local description_of = function(lines, plugin, known)
  local paragraph, title = {}, nil
  for _, line in ipairs(lines) do
    local kept = vim.trim(inline(line, plugin, known))
    if line:match("^%s*$") then
      if #paragraph > 0 then
        break
      end
    elseif line:match("^#") then
      title = title or vim.trim(line:gsub("^#+", ""))
    elseif kept ~= "" then
      paragraph[#paragraph + 1] = kept
    end
  end
  return #paragraph > 0 and table.concat(paragraph, " ") or title or ""
end

local converted = function(written, state, plugin)
  local was_commenting = state.commenting
  local line = state.fenced and written or blocks.uncommented(written, state)
  local marks, text = line:match("^(#+)%s+(.-)%s*$")
  if state.fenced or line:match("^%s*```") then
    return blocks.code(line, state)
  elseif not line:match("%S") then
    return (was_commenting or line ~= written) and {} or { "" }
  elseif text then
    return heading.lines(plugin, marks, text, state.taken)
  end
  local kept = inline(line:match("^%s*(<%a.*)") or line, plugin, state.known)
  if not kept:match("%S") then
    return {}
  end
  return line:match("^%s*|") and { kept } or wrap(kept)
end

local header_of = function(plugin, description)
  local header, gap = ("*%s.txt*"):format(plugin), "  "
  for word in description:gmatch("%S+") do
    if width.of(header) + #gap + width.of(word) > width.columns then
      break
    end
    header, gap = header .. gap .. word, " "
  end
  return header
end

return function(readme)
  local lines = vim.split(readme.markdown, "\n", { plain = true })
  local known = heading.tags(readme.plugin, lines)
  local page = { header_of(readme.plugin, description_of(lines, readme.plugin, known)) }
  local state = { taken = {}, fenced = false, commenting = false, known = known }
  for _, line in ipairs(lines) do
    for _, kept in ipairs(converted(line, state, readme.plugin)) do
      if kept ~= "" or page[#page] ~= "" or state.fenced then
        page[#page + 1] = kept
      end
    end
  end
  page[#page + 1] = "vim:tw=78:ts=8:ft=help:norl:"
  return page
end
