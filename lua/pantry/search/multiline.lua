local collection = require("pantry.search.collection")

local newline_classes = ".iIkKfFpPsSdDxXoOwWhHaAlLuU"
local magic_modes = { m = true, M = true, v = true, V = true }

local repeated_zero_times = function(pattern, at, mode)
  local opening = mode == "v" and "^%{" or "^\\%{"
  return pattern:find(opening .. "%-?0*,?0+\\?%}", at) ~= nil
end

return function(pattern, magic, engine, literal_escapes)
  local explicit = pattern:match("^\\%%#=([012])")
  local prefix = explicit and 5 or 0
  if not pattern:find("[\\\n]", prefix + 1) then
    return false, pattern, prefix
  end

  local backtracking = (tonumber(explicit) or engine) == 1
  local mode = magic == false and "M" or "m"
  local at, copied = prefix + 1, 1
  local groups, spans, pieces = {}, false, nil
  while at <= #pattern do
    local char = pattern:sub(at, at)
    local escaped = char == "\\"
    if escaped then
      at = at + 1
      char = pattern:sub(at, at)
    end
    local punctuation = escaped == (mode ~= "v")
    local next_char = pattern:sub(at + 1, at + 1)
    local extended = escaped and char == "_"
    if extended then
      at = at + (next_char == "\\" and 2 or 1)
      char = pattern:sub(at, at)
    end

    local atom_spans = (not extended and escaped and char == "n")
      or (extended and char ~= "" and newline_classes:find(char, 1, true) ~= nil)
    if char == "[" and (extended or escaped == (mode == "M" or mode == "V")) then
      local last, has_newline, escapes = collection(pattern, at + 1, backtracking, literal_escapes)
      if last then
        at, atom_spans = last, extended or has_newline
        if escapes then
          pieces = pieces or {}
          for _, escape in ipairs(escapes) do
            pieces[#pieces + 1] = pattern:sub(copied, escape) .. "\\"
            copied = escape + 1
          end
        end
      end
    elseif not extended then
      if escaped and magic_modes[char] then
        mode = char
      elseif
        (punctuation and char == "(")
        or (punctuation and char == "%" and next_char == "(")
        or (escaped and char == "z" and next_char == "(")
      then
        groups[#groups + 1], spans = { close = ")", spans = spans }, false
        at = at + (char == "(" and 0 or 1)
      elseif punctuation and char == "%" and next_char == "[" then
        groups[#groups + 1], spans = { close = "]", spans = spans }, false
        at = at + 1
      elseif (punctuation and char == ")") or (not escaped and char == "]") then
        local group = groups[#groups]
        if group and group.close == char then
          atom_spans, spans, groups[#groups] = spans, group.spans, nil
        end
      end
    end
    spans = spans or atom_spans and not repeated_zero_times(pattern, at + 1, mode)
    at = at + 1
  end

  if pieces then
    pieces[#pieces + 1] = pattern:sub(copied)
    pattern = table.concat(pieces)
  end
  return spans, pattern, prefix
end
