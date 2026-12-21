local entry = function(line)
  return line:match("^:%u") or line:match("^%s*%S+%s+= ") or line:match("^[%w_.:]+%(.*%)$")
end

local group_of = function(section, line, number)
  local name, last = line:match("^%s*([^.= ]+)%."), section.groups[#section.groups]
  if name and last and last.name == name then
    last.count, last.last = last.count + 1, number
  elseif name then
    section.groups[#section.groups + 1] = { name = name, line = number, last = number, count = 1 }
  end
end

local outline = function(lines)
  local sections = {}
  for number, line in ipairs(lines) do
    local title, tag = line:match("^(%S.-)%s+%*([^*%s|]+)%*$")
    local section = sections[#sections]
    if title and number > 1 then
      sections[#sections + 1] = { title = title, tag = tag, line = number, count = 0, groups = {} }
    elseif section and entry(line) then
      section.count = section.count + 1
      group_of(section, line, number)
    end
  end
  for _, section in ipairs(sections) do
    section.groups = vim.tbl_filter(function(group)
      return group.count > 1
    end, section.groups)
  end
  return sections
end

local at = function(sections, number)
  local section
  for _, candidate in ipairs(sections) do
    if candidate.line <= number then
      section = candidate
    end
  end
  local group = section
    and vim.iter(section.groups):find(function(candidate)
      return candidate.line <= number and number <= candidate.last
    end)
  return section, group
end

return setmetatable({ at = at }, {
  __call = function(_, lines)
    return outline(lines)
  end,
})
