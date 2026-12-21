local heading = require("pantry.helptools.core.readme_page.heading")

return function(line, plugin)
  return (
    line
      :gsub(" ?!%b[]%b()", "")
      :gsub("</?%a[%w%-]*%f[%s/>][^>]*>", "")
      :gsub("%[([^%]]*)%]%(([^)]*)%)", function(text, address)
        local anchor = address:match("^#(.+)")
        if anchor then
          return ("|%s-%s|"):format(plugin, heading.slug(anchor))
        end
        return text == "" and "" or ("%s <%s>"):format(text, address)
      end)
      :gsub("%*%*(.-)%*%*", "%1")
  )
end
