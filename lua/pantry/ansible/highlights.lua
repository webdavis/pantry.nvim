local M = { actions = {} }

local LINKS = {
  PantryAnsibleOk = "DiagnosticOk",
  PantryAnsibleChanged = "DiagnosticWarn",
  PantryAnsibleFailed = "DiagnosticError",
  PantryAnsibleSkipped = "Comment",
  PantryAnsibleRunning = "DiagnosticInfo",
  PantryAnsibleHeading = "Title",
  PantryAnsibleKey = "Special",
  PantryAnsibleSelected = "CursorLine",
  PantryAnsibleDim = "Comment",
}

local group

local define = function()
  for name, link in pairs(LINKS) do
    vim.api.nvim_set_hl(0, name, { link = link, default = true })
  end
end

M.setup = function()
  define()
  group = vim.api.nvim_create_augroup("pantry.ansible.highlights", {})
  -- A colorscheme clears every group first.
  vim.api.nvim_create_autocmd("ColorScheme", { group = group, callback = define })
end

M.disable = function()
  if group then
    vim.api.nvim_del_augroup_by_id(group)
    group = nil
  end
  for name, link in pairs(LINKS) do
    if vim.api.nvim_get_hl(0, { name = name }).link == link then
      vim.api.nvim_set_hl(0, name, {})
    end
  end
end

M.health = function() end

return M
