local M = {}

local file = function(source)
  return source:match("^(.*):%d+$")
end

local same = function(a, b)
  if a == b or not a or not b then
    return true
  end
  local a_file, b_file = file(a), file(b)
  return not (a_file and b_file) and (a_file or a) == (b_file or b)
end

M.findings = function(sets, allowed)
  allowed = allowed or {}
  local seen, findings = {}, {}
  for _, set in ipairs(sets) do
    local key = table.concat({ set.mode, set.buffer or "", set.keys }, "\0")
    local earlier = seen[key]
    if earlier and not same(earlier.source, set.source) and not allowed[set.keys] then
      findings[#findings + 1] = {
        check = "clash",
        mode = set.mode,
        keys = set.keys,
        source = set.source,
        message = ("%s was set by %s, then by %s"):format(set.keys, earlier.source, set.source),
      }
    end
    seen[key] = set
  end
  return findings
end

return M
