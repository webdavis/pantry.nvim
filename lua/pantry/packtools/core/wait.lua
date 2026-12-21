local M = {}

local day = 86400

M.pick = function(commits, now, days)
  for _, commit in ipairs(commits) do
    if commit.date <= now - days * day then
      return { rev = commit.rev }
    end
  end
end

return M
