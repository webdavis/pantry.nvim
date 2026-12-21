local is_command = function(word)
  return #word >= 3 and ("command"):sub(1, #word) == word
end

local command_of = function(rest, desc, number)
  local command = { desc = desc, nargs = "0", bang = false, range = false, buffer = false, line = number }
  local attribute, after = rest:match("^%-(%S+)%s+(.*)")
  while attribute do
    local key, value = attribute:match("^(%a+)=?(.*)")
    if key == "nargs" then
      command.nargs = value
    elseif key == "range" then
      command.range = value == "" and "." or value
    elseif key == "bang" or key == "buffer" then
      command[key] = true
    end
    rest = after
    attribute, after = rest:match("^%-(%S+)%s+(.*)")
  end
  command.name = rest:match("^(%u[%w]*)%f[^%w]")
  return command.name and command
end

return function(text)
  local found, skipped, comment, number = {}, 0, nil, 0
  for line in (text .. "\n"):gmatch("(.-)\n") do
    number = number + 1
    local word, rest = line:match("^%s*(%a+)!?%s+(.*)")
    if word and is_command(word) then
      local command = command_of(rest, comment, number)
      found[#found + 1] = command
      skipped = skipped + (command and 0 or 1)
    elseif word and word:match("^exe") and rest:match("com%a*!?%s") then
      skipped = skipped + 1
    end
    comment = line:match('^%s*"%s*(.-)%s*$')
  end
  return found, skipped
end
