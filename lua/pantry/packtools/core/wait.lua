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
  return { message = ("%d new commits, the first qualifies in %d days"):format(#commits, days_left) }
end

return M
