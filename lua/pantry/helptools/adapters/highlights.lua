local links =
  { HelptoolsBar = "DiagnosticInfo", HelptoolsRule = "FloatBorder", HelptoolsTitle = "Title", HelptoolsKey = "Special" }

return function()
  for name, link in pairs(links) do
    vim.api.nvim_set_hl(0, name, { link = link, default = true })
  end
  vim.api.nvim_set_hl(0, "HelptoolsHere", { bold = true, default = true })
end
