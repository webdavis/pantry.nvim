-- Runs in a child Neovim started with -l: prints the plugin list a file returns as JSON, or why it failed.
local file = arg[1]
local lua_root = vim.fs.dirname(vim.fs.dirname(vim.fs.dirname(vim.fs.dirname(vim.fs.abspath(arg[0])))))
local folder = vim.fs.dirname(file)
package.path = table.concat({ folder .. "/?.lua", folder .. "/?/init.lua", lua_root .. "/?.lua", package.path }, ";")

local ok, list = pcall(dofile, file)
local readable = ok and type(list) == "table" and require("pantry.packtools.core.list_diff").readable(list)
io.stdout:write(vim.json.encode(readable or { error = ok and "does not return a list" or tostring(list) }))
