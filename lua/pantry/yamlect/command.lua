local M = {}
local name = "Yamlect"

M.assert_available = function(api, owner)
  local registered = api.nvim_get_commands({ builtin = false })[name]
  if registered and (owner == nil or registered.callback ~= owner) then
    error(":Yamlect already belongs to another command", 0)
  end
end

M.pick = function(select_type, session, buf)
  assert(session.can_set(buf), "yamlect: expected a loaded YAML buffer or one yamlect named")
  select_type(session.names(), { prompt = "Yamlect type" }, function(choice)
    if choice and session.can_set(buf) then
      session.set(buf, choice)
    end
  end)
end

M.new = function(api, subcommands)
  local names = vim.tbl_keys(subcommands)
  table.sort(names)

  local function run(event)
    local subcommand = subcommands[event.fargs[1]]
    if not subcommand then
      error("Usage: :Yamlect " .. table.concat(names, "|"), 0)
    end
    if #event.fargs > (subcommand.complete and 2 or 1) then
      error("Too many arguments for :Yamlect " .. event.fargs[1], 0)
    end
    subcommand.run(event.fargs[2])
  end

  local function complete(prefix, line, pos)
    local words = vim.split(line:sub(1, pos - #prefix), "%s+", { trimempty = true })
    local choices
    if words[#words] == name then
      choices = names
    elseif words[#words - 1] == name then
      local subcommand = subcommands[words[#words]]
      choices = subcommand and subcommand.complete and subcommand.complete()
    end
    return vim.tbl_filter(function(choice)
      return vim.startswith(choice, prefix)
    end, choices or {})
  end

  api.nvim_create_user_command(name, run, {
    nargs = "+",
    complete = complete,
    desc = "Explain or change the YAML type",
    force = false,
  })
  local function unregister()
    local registered = api.nvim_get_commands({ builtin = false })[name]
    if registered and registered.callback == run then
      api.nvim_del_user_command(name)
    end
  end
  return unregister, run
end

return M
