local root = vim.fn.getcwd()
vim.opt.runtimepath:prepend(root)
for _, dep in ipairs({ "nvim-treesitter", "nvim-treesitter-context", "nvim-treesitter-textobjects" }) do
  vim.opt.runtimepath:append(root .. "/deps/" .. dep)
end
require("nvim-treesitter").setup({ install_dir = root .. "/deps/parsers" })
for _, name in ipairs({ "GIT_DIR", "GIT_WORK_TREE", "GIT_INDEX_FILE" }) do
  vim.env[name] = nil
end
