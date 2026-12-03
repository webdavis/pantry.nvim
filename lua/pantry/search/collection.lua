local always_escaped = "]^-\\"
local extended_escapes = "rtebdoxuU"

local digit, octal, upper, lower, upper_hex, lower_hex, underscore = 2, 4, 8, 16, 32, 64, 1
local range_flags =
  { ["0-9"] = digit, ["0-7"] = octal, ["A-Z"] = upper, ["a-z"] = lower, ["A-F"] = upper_hex, ["a-f"] = lower_hex }
local optimized_classes = {
  [digit] = true,
  [octal] = true,
  [upper] = true,
  [lower] = true,
  [upper + lower] = true,
  [upper + lower + underscore] = true,
  [digit + upper + lower + underscore] = true,
  [digit + upper_hex + lower_hex] = true,
}

local optimized_newline = function(pattern, at, last)
  local flags, newline = 0, false
  while at < last do
    local char = pattern:sub(at, at)
    if pattern:sub(at, at + 1) == "\\n" then
      newline, at = true, at + 2
    elseif char == "\n" then
      newline, at = true, at + 1
    elseif char == "_" then
      flags, at = bit.bor(flags, underscore), at + 1
    else
      local flag = range_flags[pattern:sub(at, at + 2)]
      if not flag or at + 2 >= last then
        return false
      end
      flags, at = bit.bor(flags, flag), at + 3
    end
  end
  return newline and optimized_classes[flags] == true
end

local posix =
  " alnum alpha backspace blank cntrl digit escape fname graph ident keyword lower print punct return space tab upper xdigit "

local nested = function(pattern, at)
  local delimiter = pattern:sub(at + 1, at + 1)
  if delimiter == ":" then
    local name = pattern:match("^%[:([a-z]+):%]", at)
    if name and posix:find(" " .. name .. " ", 1, true) then
      return at + #name + 3, false
    end
  elseif delimiter == "." or delimiter == "=" then
    local _, last = pattern:find("^.[\128-\191]*", at + 2)
    if last and pattern:sub(last + 1, last + 2) == delimiter .. "]" then
      return last + 2, delimiter == "."
    end
  end
end

local numbers = { d = "^%d+", x = "^%x%x?", u = "^%x%x?%x?%x?", U = "^%x%x?%x?%x?%x?%x?%x?%x?" }

local escape_end = function(pattern, at, escape)
  local number = numbers[escape]
  if escape == "o" then
    local first = pattern:sub(at + 1, at + 1)
    number = first <= "3" and "^[0-7][0-7]?[0-7]?" or "^[0-7][0-7]?"
  end
  if number then
    local _, last = pattern:find(number, at + 1)
    return last or at - 1
  end
  return at
end

return function(pattern, first, backtracking, literal_escapes)
  local negated = pattern:sub(first, first) == "^"
  local start = negated and first + 1 or first
  local at = start
  local spans, range, range_start, newline = false, false, false, false
  local escapes
  while at <= #pattern do
    local char = pattern:sub(at, at)
    local single = true
    if char == "]" and at > start then
      local optimized = not backtracking and newline and optimized_newline(pattern, start, at)
      return at, spans or optimized, escapes
    elseif
      char == "-"
      and range_start
      and not range
      and pattern:sub(at + 1, at + 1) ~= "]"
      and not (backtracking and pattern:sub(at + 1, at + 2) == "\\n")
    then
      range, at = true, at + 1
    else
      if char == "\\" then
        local escape = pattern:sub(at + 1, at + 1)
        local extended = escape ~= "" and extended_escapes:find(escape, 1, true)
        if escape == "n" then
          newline, at = true, at + 1
          if backtracking or not range and pattern:sub(at + 1, at + 1) ~= "-" then
            spans, single = spans or not negated, false
          end
        elseif (escape ~= "" and always_escaped:find(escape, 1, true)) or (extended and not literal_escapes) then
          at = escape_end(pattern, at + 1, escape)
        elseif extended then
          escapes = escapes or {}
          escapes[#escapes + 1] = at
        end
      elseif char == "[" then
        local last, collating = nested(pattern, at)
        if last then
          at, single = last, collating
        end
      elseif char == "\n" then
        newline = true
      elseif char:byte() >= 128 then
        local _, last = pattern:find("^.[\128-\191]*", at)
        at = last
      end
      range_start, range, at = single and not range, false, at + 1
    end
  end
end
