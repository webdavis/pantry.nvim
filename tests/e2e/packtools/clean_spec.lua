local t = require("test.testutil")
local repos = require("tests.helpers.packtools_repos")

local config = [[
vim.opt.runtimepath:prepend(%q)
local repos = %q
vim.pack.add({ repos .. "/pantry" }, { confirm = false })
local plugins = { { src = repos .. "/kept" } }
if vim.env.WITH_GONE then
  plugins[2] = { src = repos .. "/gone" }
end
require("pantry.packtools").setup({ plugins = plugins })
]]

local nvim = function(home, command, extra)
  local argv = { vim.v.progpath, "--headless", "-u", home .. "/init.lua", "+" .. command, "+qa" }
  local env = vim.tbl_extend("force", repos.xdg(home), extra or {})
  local done = vim.system(argv, { env = env, text = true }):wait()
  return { code = done.code, stdout = done.stdout }
end

t.describe("packtools clean from the command line", function()
  local home

  t.before_each(function()
    home = repos.home()
    for _, name in ipairs({ "pantry", "kept", "gone" }) do
      repos.repository(home, name, { ["plugin/" .. name .. ".lua"] = { "" } })
    end
    vim.fn.writefile(vim.split(config:format(vim.fn.getcwd(), home .. "/repos"), "\n"), home .. "/init.lua")
    nvim(home, "lua require('pantry.packtools').json('restore')", { WITH_GONE = "1" })
  end)

  t.after_each(function()
    vim.fn.delete(home, "rf")
  end)

  t.it("deletes the plugin no longer listed and keeps the one added outside the list", function()
    local cleaned = nvim(home, "lua require('pantry.packtools').json('clean')")

    local folders = {}
    for _, name in ipairs({ "pantry", "kept", "gone" }) do
      folders[name] = vim.fn.isdirectory(home .. "/data/nvim/site/pack/core/opt/" .. name)
    end
    t.eq({ 0, '[{"plugin":"gone"}]\n', { pantry = 1, kept = 1, gone = 0 } }, {
      cleaned.code,
      cleaned.stdout,
      folders,
    })
  end)
end)
