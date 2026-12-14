local M = {}

-- Neovim itself reads the files of a plugin already loaded or on the path, and a plugin may refuse to define a
-- command that already exists, so those plugins wait for an undefined command instead of a stand-in.
local undefined = function(entry, ports)
  ports.events.once({ event = "CmdUndefined", pattern = entry.cmds }, function()
    if ports.loader.loaded(entry) and not ports.early[entry.name] then
      return ports.packadd(entry, "files")
    end
    ports.loader.load(entry, "command")
  end)
end

local stand_in = function(entry, name, ports)
  return ports.commands.add(name, {
    load = function()
      ports.loader.load(entry, "command")
    end,
    missing = function()
      ports.notice({ plugin = entry.name, field = "cmds", message = "did not define the command " .. name })
    end,
  })
end

M.arm = function(entries, ports)
  local standing, problems = {}, {}
  for _, entry in ipairs(entries) do
    standing[entry.name] = {}
    if entry.cmds and (ports.loader.loaded(entry) or ports.early[entry.name]) then
      undefined(entry, ports)
    else
      for _, name in ipairs(entry.cmds or {}) do
        if ports.commands.exists(name) then
          problems[#problems + 1] =
            { plugin = entry.name, field = "cmds", message = ("names %s, which is already defined"):format(name) }
        else
          table.insert(standing[entry.name], stand_in(entry, name, ports))
        end
      end
    end
  end
  return standing, problems
end

-- A plugin that defines a listed command without a bang fails while a stand-in of it exists.
M.remove = function(stand_ins, remove)
  for _, one in ipairs(stand_ins or {}) do
    remove(one)
  end
end

return M
