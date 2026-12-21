local counted

return function()
  if not counted then
    local file = require("pantry.helptools.adapters.state_file")("commands.json")
    local config = vim.fs.normalize(vim.fn.stdpath("config")) .. "/"
    local commands = require("pantry.helptools.adapters.live_commands")
    local owned = require("pantry.helptools.core.command_owners")(commands, config)
    counted = require("pantry.helptools.core.command_counter")(file, owned)
  end
  return counted
end
