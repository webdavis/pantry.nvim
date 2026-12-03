local M = {}

M.text = function(view)
  return view and ("%d/%d"):format(view.place.current, #view.matches) or ""
end

local published = ""

M.publish = function(text)
  if text ~= published then
    published = text
    vim.api.nvim_exec_autocmds("User", { pattern = "PantrySearch", modeline = false })
  end
end

return M
