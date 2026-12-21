local heading = require("pantry.helptools.core.readme_page.heading")

local markup_dropped = function(line, plugin, known)
  return (
    line
      :gsub(" ?!%b[]%b()", "")
      :gsub("</?%a[%w%-]*%f[%s/>][^>]*>", "")
      :gsub("%[([^%]]*)%]%(([^)]*)%)", function(text, address)
        local anchor = address:match("^#(.+)")
        if anchor then
          local slug = heading.slug(anchor)
          return known[slug] and ("|%s-%s|"):format(plugin, slug) or text
        end
        return text == "" and "" or ("%s <%s>"):format(text, address)
      end)
      :gsub("%*%*(.-)%*%*", "%1")
  )
end

return function(line, plugin, known)
  local spans = {}
  local hidden = line:gsub("`[^`]*`", function(span)
    spans[#spans + 1] = span
    return "\1" .. #spans .. "\2"
  end)
  return (markup_dropped(hidden, plugin, known):gsub("\1(%d+)\2", function(at)
    return spans[tonumber(at)]
  end))
end
