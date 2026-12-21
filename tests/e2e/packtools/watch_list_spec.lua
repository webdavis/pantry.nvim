local t = require("test.testutil")
local Helpers = require("tests.helpers")
local repos = require("tests.helpers.packtools_repos")
local n = Helpers.n

local saved = {
  "local folder = require('folder_module')",
  "return { { src = 'https://github.com/x/a.nvim' }, folder.missing, { src = 'https://github.com/x/b.nvim' } }",
}

local save = function(file, lines)
  n.exec_lua(
    [[
    _G.notes = {}
    vim.notify = function(message) table.insert(_G.notes, message) end
    local path, lines = ...
    vim.cmd.edit(path)
    vim.api.nvim_buf_set_lines(0, 0, -1, false, lines)
    vim.cmd.write()
  ]],
    file,
    lines
  )
end

local notes = function(ms)
  return n.exec_lua(("vim.wait(%d, function() return #_G.notes > 0 end) return _G.notes"):format(ms))
end

t.describe("packtools watching the plugin list file", function()
  local home, file

  local watch = function(lines)
    vim.fn.writefile(lines, file)
    repos.start(home)
    n.exec_lua([[require("pantry.packtools").setup({ plugins = dofile(...), list_file = ... })]], file)
  end

  t.before_each(function()
    home = repos.home()
    file = home .. "/lua/plugins.lua"
    vim.fn.mkdir(home .. "/lua", "p")
    vim.fn.writefile({ "return {}" }, home .. "/lua/folder_module.lua")
  end)

  t.after_each(function()
    vim.fn.delete(home, "rf")
  end)

  t.it("reads the saved list in another Neovim and names what changed, leaving this one as it is", function()
    watch({ "return {}" })

    save(file, saved)

    t.eq({
      { "packtools: plugins.lua changed: a.nvim added; b.nvim added; restart Neovim to apply" },
      {},
    }, { notes(5000), n.exec_lua("return vim.pack.get()") })
  end)

  t.it("finds no change in a key table that holds a function", function()
    vim.fn.mkdir(home .. "/c", "p")
    local c = ("{ dir = %q, when = { event = 'User', pattern = 'Never' }, keys = { { '-', function() end, desc = 'c' } } }"):format(
      home .. "/c"
    )
    watch({ "return { " .. c .. " }" })

    save(file, { "return { " .. c .. ", { src = 'https://github.com/x/a.nvim' } }" })

    t.eq({ "packtools: plugins.lua changed: a.nvim added; restart Neovim to apply" }, notes(5000))
  end)

  t.it("names a key whose lhs changed", function()
    vim.fn.mkdir(home .. "/c", "p")
    local c = ("{ dir = %q, when = { event = 'User', pattern = 'Never' }, keys = { { %%q, function() end, desc = 'c' } } }"):format(
      home .. "/c"
    )
    watch({ "return { " .. c:format("<leader>x") .. " }" })

    save(file, { "return { " .. c:format("<leader>y") .. " }" })

    t.eq({
      "packtools: plugins.lua changed: c keys "
        .. '{ { ["1"] = "<leader>x", ["2"] = "<function>", desc = "c" } } → '
        .. '{ { ["1"] = "<leader>y", ["2"] = "<function>", desc = "c" } }; restart Neovim to apply',
    }, notes(5000))
  end)

  t.it("stops watching once packtools is disabled", function()
    watch({ "return {}" })
    n.exec_lua("require('pantry.packtools').disable()")

    save(file, saved)

    t.eq({ {}, false }, {
      notes(1000),
      n.exec_lua("return (pcall(vim.api.nvim_get_autocmds, { group = 'pantry.packtools.list_watch' }))"),
    })
  end)
end)
