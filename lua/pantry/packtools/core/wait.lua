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

M.apply = function(ports, changed, wanted)
  local rows, young = {}, {}
  for name, commits in vim.spairs(ports.commits(wanted)) do
    local picked = M.pick(commits, ports.now(), ports.wait_days)
    if picked and picked.rev then
      for _, row in
        ipairs(changed(function()
          ports.revert(name, picked.rev)
        end))
      do
        row.restart = row.to and true or nil
        rows[#rows + 1] = row
      end
    elseif picked then
      young[#young + 1] = { plugin = name, message = picked.message }
    end
  end
  return vim.list_extend(rows, young)
end

return M
