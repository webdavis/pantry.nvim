local place_of = function(command)
  if command.callback then
    local info = debug.getinfo(command.callback, "S")
    local file = info.source:match("^@(.+)")
    if file then
      return vim.fs.normalize(file), info.linedefined
    end
  end
  local script = command.script_id > 0 and vim.fn.getscriptinfo({ sid = command.script_id })[1]
  return script and vim.fs.normalize(script.name) or nil
end

return function()
  local records = {}
  for name, command in pairs(vim.api.nvim_get_commands({})) do
    local file, line = place_of(command)
    records[#records + 1] = {
      name = name,
      desc = command.desc or command.callback and command.definition or "",
      nargs = command.nargs,
      bang = command.bang,
      range = command.range,
      file = file,
      line = line,
    }
  end
  return records
end
