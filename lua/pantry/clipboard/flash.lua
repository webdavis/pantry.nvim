local M = {}

local namespace = vim.api.nvim_create_namespace("pantry.clipboard.flash")

M.define = function()
  vim.api.nvim_set_hl(0, "PantryClipboardCopy", { link = "IncSearch", default = true })
end

M.for_operator = function(option)
  if type(option) == "table" and option.operator == false then
    return false
  end
  return option
end

M.show = function(buf, range, option, highlight)
  if option == false or not range then
    return
  end
  local start = { range.from[1] - 1, range.from[2] }
  local finish = { range.to[1] - 1, range.to[2] }
  local timeout = type(option) == "table" and option.timeout or 200
  local opts = { regtype = range.regtype, inclusive = true, timeout = timeout }
  highlight(buf, namespace, "PantryClipboardCopy", start, finish, opts)
end

return M
