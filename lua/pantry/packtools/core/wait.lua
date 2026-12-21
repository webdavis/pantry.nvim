local M = {}

local day = 86400

M.pick = function(commits, now, days)
  for _, commit in ipairs(commits) do
    if commit.date <= now - days * day then
      return { rev = commit.rev }
    end
  end
  local first = commits[#commits]
  if not first then
    return nil
  end
  local days_left = math.ceil((first.date + days * day - now) / day)
  local counted = function(count, word)
    return ("%d %s%s"):format(count, word, count == 1 and "" or "s")
  end
  return {
    message = ("%s, the first qualifies in %s"):format(counted(#commits, "new commit"), counted(days_left, "day")),
  }
end

return M
