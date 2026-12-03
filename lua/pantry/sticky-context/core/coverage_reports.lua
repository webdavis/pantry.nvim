local file_count = function(report)
  local count = 0
  for _, lines in pairs(report.files) do
    if next(lines) then
      count = count + 1
    end
  end
  return count
end

return function(held, report)
  local count = file_count(report)
  if count == 0 then
    return held
  end
  if held and count * 2 < held.count then
    return { full = held.full, partial = report, count = held.count }
  end
  return { full = report, count = count }
end
