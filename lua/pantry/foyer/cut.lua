local M = {}

local lines_of = function(section, shown)
  return shown + (shown < section.count and 1 or 0)
end

M.plan = function(sections, height, footer, gaps)
  local shown = {}
  for index, section in ipairs(sections) do
    shown[index] = math.min(section.count, section.cap or section.count)
  end
  local needed = function(with_gaps)
    local total = 1 + (footer and 1 or 0) + (with_gaps and (footer and 3 or 2) or 0) + math.max(0, #sections - 1)
    for index, section in ipairs(sections) do
      total = total + 1 + lines_of(section, shown[index])
    end
    return total
  end
  if gaps == nil then
    gaps = needed(true) <= height
  end
  while needed(gaps) > height do
    local longest, step
    for index, section in ipairs(sections) do
      local fewer = shown[index] == section.count and 2 or 1
      local is_cuttable = shown[index] - fewer >= math.max(1, section.keep or 0)
      local is_longest = not longest or lines_of(section, shown[index]) >= lines_of(sections[longest], shown[longest])
      if is_cuttable and is_longest then
        longest, step = index, fewer
      end
    end
    if not longest then
      break
    end
    shown[longest] = shown[longest] - step
  end
  return { gaps = gaps, shown = shown }
end

return M
