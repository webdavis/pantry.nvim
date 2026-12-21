local M = {}

local scalar = function(value)
  if value == nil or value == vim.NIL then
    return "null"
  elseif type(value) == "string" then
    return value == "" and '""' or value
  end
  return tostring(value)
end

local render
render = function(value, indent, out)
  local pad = (" "):rep(indent)
  if type(value) ~= "table" then
    for _, line in ipairs(vim.split(scalar(value), "\n")) do
      out[#out + 1] = pad .. line
    end
  elseif vim.tbl_isempty(value) then
    out[#out + 1] = pad .. (vim.islist(value) and "[]" or "{}")
  elseif vim.islist(value) then
    for _, item in ipairs(value) do
      if type(item) == "table" and not vim.tbl_isempty(item) then
        out[#out + 1] = pad .. "-"
        render(item, indent + 2, out)
      else
        out[#out + 1] = pad .. "- " .. (type(item) == "table" and (vim.islist(item) and "[]" or "{}") or scalar(item))
      end
    end
  else
    local keys = vim.tbl_keys(value)
    table.sort(keys)
    for _, key in ipairs(keys) do
      local item = value[key]
      if type(item) == "table" and not vim.tbl_isempty(item) then
        out[#out + 1] = pad .. key .. ":"
        render(item, indent + 2, out)
      else
        local text = type(item) == "table" and (vim.islist(item) and "[]" or "{}") or scalar(item)
        out[#out + 1] = pad .. key .. ": " .. text:gsub("\n", " ")
      end
    end
  end
  return out
end

M.lines = function(value)
  return render(value, 0, {})
end

M.from_vault = function(problem)
  return problem:find("[Dd]ecrypt") ~= nil or problem:find("[Vv]ault") ~= nil
end

return M
