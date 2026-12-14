local M = {}

M.print = function(findings, checks, write)
  local count = 0
  for _, finding in ipairs(findings) do
    if vim.list_contains(checks, finding.check) then
      write(
        ("%s: %s: %s %s: %s"):format(finding.source or "-", finding.check, finding.mode, finding.keys, finding.message)
      )
      count = count + 1
    end
  end
  return count
end

return M
