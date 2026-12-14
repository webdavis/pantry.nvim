local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")
vim.opt.runtimepath:prepend(root)
for _, dep in ipairs({ "nvim-treesitter", "nvim-treesitter-textobjects" }) do
  vim.opt.runtimepath:append(root .. "/deps/" .. dep)
end
require("nvim-treesitter").setup({ install_dir = root .. "/deps/parsers" })

vim.g.mapleader = " "
local opts = vim.env.TRY_OPTS and dofile(vim.env.TRY_OPTS) or {}
local config = {}
for _, jar in ipairs(vim.split(vim.env.TRY_JARS, " ", { trimempty = true })) do
  config[jar] = opts[jar] or {}
end
require("pantry").setup(config)
