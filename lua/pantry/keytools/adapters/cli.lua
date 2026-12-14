local M = {}

M.print = function(findings, checks, write)
  for _, finding in ipairs(findings) do
    write(("%s: %s: %s %s: %s"):format(finding.source, finding.check, finding.mode, finding.keys, finding.message))
  end
  return #findings
end

return M
