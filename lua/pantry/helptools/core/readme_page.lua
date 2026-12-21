local description_of = function(lines)
  local paragraph, title = {}, nil
  for _, line in ipairs(lines) do
    if line:match("^%s*$") then
      if #paragraph > 0 then
        break
      end
    elseif line:match("^#") then
      title = title or vim.trim(line:gsub("^#+", ""))
    else
      paragraph[#paragraph + 1] = vim.trim(line)
    end
  end
  return #paragraph > 0 and table.concat(paragraph, " ") or title or ""
end

local WIDTH = 78

local width_of = function(text)
  return select(2, text:gsub("[^\128-\191]", ""))
end

local slug_of = function(text)
  local words = vim.split(text:lower():gsub("[^%w%s%-]", ""), "[%s%-]+", { trimempty = true })
  return table.concat(words, "-")
end

local heading_of = function(plugin, text)
  local tag = ("*%s-%s*"):format(plugin, slug_of(text))
  local gap = WIDTH - width_of(text) - width_of(tag)
  return { text .. (" "):rep(gap) .. tag }
end

return function(readme)
  local lines = vim.split(readme.markdown, "\n", { plain = true })
  local page = { ("*%s.txt*  %s"):format(readme.plugin, description_of(lines)) }
  for _, line in ipairs(lines) do
    local text = line:match("^#+%s+(.-)%s*$")
    vim.list_extend(page, text and heading_of(readme.plugin, text) or { line })
  end
  return page
end
