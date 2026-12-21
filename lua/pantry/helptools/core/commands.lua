local lua_source = require("pantry.helptools.core.commands.lua_source")
local vim_source = require("pantry.helptools.core.commands.vim_source")

return function(files)
  local rows, skipped, named = {}, 0, {}
  for _, file in ipairs(files) do
    local found, unread = (file.path:match("%.vim$") and vim_source or lua_source)(file.text)
    skipped = skipped + unread
    for _, command in ipairs(found) do
      local place = { path = file.path, line = command.line }
      local earlier = named[command.name]
      if earlier then
        earlier.places[#earlier.places + 1] = place
      else
        command.path, command.places = file.path, { place }
        named[command.name] = command
        rows[#rows + 1] = command
      end
    end
  end
  return { rows = rows, skipped = skipped }
end
