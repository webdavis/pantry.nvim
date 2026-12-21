local lua_source = require("pantry.helptools.core.commands.lua_source")
local vim_source = require("pantry.helptools.core.commands.vim_source")

return function(files)
  local rows, skipped = {}, 0
  for _, file in ipairs(files) do
    local found, unread = (file.path:match("%.vim$") and vim_source or lua_source)(file.text)
    skipped = skipped + unread
    for _, command in ipairs(found) do
      command.path = file.path
      command.places = { { path = file.path, line = command.line } }
      rows[#rows + 1] = command
    end
  end
  return { rows = rows, skipped = skipped }
end
