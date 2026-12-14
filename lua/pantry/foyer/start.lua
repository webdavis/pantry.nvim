local M = {}

local TAKES_VALUE = {
  ["--cmd"] = true,
  ["-u"] = true,
  ["-i"] = true,
  ["--listen"] = true,
  ["-s"] = true,
  ["-w"] = true,
  ["-W"] = true,
  ["-T"] = true,
  ["--startuptime"] = true,
}

local has_command = function(argv)
  local index = 2
  while argv[index] and argv[index] ~= "--" do
    local argument = argv[index]
    if argument == "-c" or argument == "-S" or vim.startswith(argument, "+") then
      return true
    end
    index = index + (TAKES_VALUE[argument] and 2 or 1)
  end
  return false
end

M.is_bare = function(state)
  local is_empty = state.name == "" and #state.lines == 1 and state.lines[1] == ""
  return state.arguments == 0
    and is_empty
    and not state.stdin
    and state.reason ~= "restart"
    and not has_command(state.argv)
end

M.step = function(state)
  local is_unmoved = state.same_buffer and state.unchanged and (not state.is_late or state.mode == "n")
  if not is_unmoved then
    return "drop"
  elseif state.has_choice then
    return "open"
  elseif state.is_pending then
    return "wait"
  end
  return state.at_start and "drop" or "say"
end

return M
