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

local tagged = function(plugin, text, taken)
  if text:lower() == plugin:lower() then
    return { text }
  end
  local slug = slug_of(text)
  taken[slug] = (taken[slug] or 0) + 1
  local suffix = taken[slug] > 1 and "-" .. taken[slug] or ""
  local tag = ("*%s-%s%s*"):format(plugin, slug, suffix)
  local gap = WIDTH - width_of(text) - width_of(tag)
  if gap < 1 then
    return { (" "):rep(WIDTH - width_of(tag)) .. tag, text }
  end
  return { text .. (" "):rep(gap) .. tag }
end

local heading_of = function(plugin, marks, text, taken)
  local heading = tagged(plugin, text, taken)
  if #marks <= 2 then
    table.insert(heading, 1, ("="):rep(WIDTH))
  end
  return heading
end

local code_of = function(line, state)
  local language = line:match("^%s*```%s*(%S*)")
  if language then
    state.fenced = not state.fenced
    return { state.fenced and ">" .. language or "<" }
  end
  return { line == "" and "" or "    " .. line }
end

local inline_of = function(line, plugin)
  return (
    line
      :gsub(" ?!%b[]%b()", "")
      :gsub("</?%a[%w%-]*%f[%s/>][^>]*>", "")
      :gsub("%[([^%]]*)%]%(([^)]*)%)", function(text, address)
        local anchor = address:match("^#(.+)")
        return anchor and ("|%s-%s|"):format(plugin, slug_of(anchor)) or ("%s <%s>"):format(text, address)
      end)
  )
end

return function(readme)
  local lines = vim.split(readme.markdown, "\n", { plain = true })
  local page = { ("*%s.txt*  %s"):format(readme.plugin, description_of(lines)) }
  local state = { taken = {}, fenced = false }
  for _, line in ipairs(lines) do
    local marks, text = line:match("^(#+)%s+(.-)%s*$")
    if state.fenced or line:match("^%s*```") then
      vim.list_extend(page, code_of(line, state))
    elseif text then
      vim.list_extend(page, heading_of(readme.plugin, marks, text, state.taken))
    elseif line:match("^%s*$") then
      page[#page + 1] = ""
    else
      local kept = inline_of(line, readme.plugin)
      page[#page + 1] = kept:match("%S") and kept or nil
    end
  end
  return page
end
