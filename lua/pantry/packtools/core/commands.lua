local M = {}

-- Neovim itself reads the files of a plugin loaded at startup or already on the path, and a plugin may refuse to
-- define a command that already exists, so those plugins wait for an undefined command instead of a stand-in.
local undefined = function(entry, ports)
  ports.events.once({ event = "CmdUndefined", pattern = entry.cmds }, function()
    if ports.loader.loaded(entry) and not ports.early[entry.name] then
      return ports.packadd(entry, "files")
    end
    ports.loader.load(entry, "command")
  end)
end

M.arm = function(entries, at_startup, ports)
  local standing, startup = {}, {}
  for _, entry in ipairs(at_startup) do
    startup[entry.name] = true
  end
  for _, entry in ipairs(entries) do
    standing[entry.name] = {}
    if entry.cmds and (startup[entry.name] or ports.early[entry.name]) then
      undefined(entry, ports)
    else
      for _, name in ipairs(entry.cmds or {}) do
        local stand_ins = standing[entry.name]
        stand_ins[#stand_ins + 1] = ports.commands.add(name, {
          load = function()
            ports.loader.load(entry, "command")
          end,
          missing = function()
            ports.notice({ plugin = entry.name, field = "cmds", message = "did not define the command " .. name })
          end,
        })
      end
    end
  end
  return standing
end

-- A plugin that defines a listed command without a bang fails while a stand-in of it exists.
M.remove = function(stand_ins, remove)
  for _, stand_in in ipairs(stand_ins or {}) do
    remove(stand_in)
  end
end

return M
