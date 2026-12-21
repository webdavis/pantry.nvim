local line_at = function(text, at)
  return select(2, text:sub(1, at):gsub("\n", "")) + 1
end

local commented = function(text, at)
  local start = at
  while start > 1 and text:sub(start - 1, start - 1) ~= "\n" do
    start = start - 1
  end
  return text:sub(start, at):find("--", 1, true) ~= nil
end

local option = function(options, field)
  local _, quoted = options:match(field .. "%s*=%s*([\"'])(.-)%1")
  return quoted or options:match(field .. "%s*=%s*([^,}%s]+)")
end

local name_of = function(text, argument)
  local _, quoted = argument:match("^([\"'])([%w_]+)%1$")
  if quoted or not argument:match("^[%a_][%w_]*$") then
    return quoted
  end
  local _, constant = text:match("local%s+" .. argument .. "%f[^%w_]%s*=%s*([\"'])([%w_]+)%1")
  return constant
end

local found_at = function(text, call, at, buffer)
  local argument, rest = (buffer and call:gsub("^%(%s*[^,]-,", "(") or call):match("^%(%s*([^,]-)%s*,(.*)")
  local name = argument and name_of(text, argument)
  if not name then
    return nil
  end
  local options = rest:match("(%b{})%s*,?%s*%)$") or ""
  local range = option(options, "range")
  return {
    name = name,
    desc = option(options, "desc"),
    nargs = option(options, "nargs") or "0",
    bang = option(options, "bang") == "true",
    range = (range == "true" and ".") or (range ~= nil and range ~= "false" and range),
    buffer = buffer,
    line = line_at(text, at),
  }
end

return function(text)
  local found, skipped = {}, 0
  for at, kind, call in text:gmatch("()nvim_(%w*_?)create_user_command%s*(%b())") do
    local command = not commented(text, at) and found_at(text, call, at, kind == "buf_")
    if command then
      found[#found + 1] = command
    elseif command == nil then
      skipped = skipped + 1
    end
  end
  return found, skipped
end
