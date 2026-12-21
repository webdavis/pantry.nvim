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
  local rows, young, unwaited = {}, {}, {}
  for name, commits in vim.spairs(ports.commits(wanted)) do
    local failed = type(commits) == "string"
    local picked = commits and not failed and M.pick(commits, ports.now(), ports.wait_days)
    if failed then
      young[#young + 1] = { plugin = name, message = commits }
    elseif not commits then
      unwaited[#unwaited + 1] = name
    elseif picked and picked.rev then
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
  if #unwaited > 0 then
    vim.list_extend(
      rows,
      changed(function()
        ports.pack.update(unwaited, { force = true })
      end)
    )
  end
  for _, name in ipairs(unwaited) do
    rows[#rows + 1] =
      { plugin = name, message = "updated without waiting: version ranges and tags don't wait", info = true }
  end
  return vim.list_extend(rows, young)
end

return M
