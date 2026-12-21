local t = require("test.testutil")

local helptools = require("pantry.helptools")

t.describe("helptools build", function()
  require("tests.helpers.helptools_data")()

  t.it("writes a plugin's page into its own help folder and makes its tags known", function()
    local dir = vim.fs.joinpath(vim.fn.tempname(), "fakeplug")
    vim.fn.mkdir(dir .. "/plugin", "p")
    vim.fn.writefile({ "# fakeplug", "", "A fake plugin.", "", "## Usage", "", "Use it." }, dir .. "/README.md")
    vim.fn.writefile({ 'vim.api.nvim_create_user_command("Fake", function() end, {})' }, dir .. "/plugin/fake.lua")
    vim.opt.rtp:append(dir)

    local path = helptools.build("fakeplug")

    vim.opt.rtp:remove(dir)
    vim.fn.delete(vim.fs.dirname(dir), "rf")
    t.eq({
      vim.fs.joinpath(vim.fn.stdpath("data"), "helptools", "doc", "fakeplug.txt"),
      { "fakeplug-commands", "fakeplug-usage" },
      ":Fake",
    }, {
      path,
      vim.fn.sort(vim.fn.getcompletion("fakeplug-", "help")),
      vim.fn.readfile(path)[#vim.fn.readfile(path) - 2],
    })
  end)

  t.it("lists the live commands of a loaded plugin installed through a symlink", function()
    local parent = vim.fn.tempname()
    local real, link = vim.fs.joinpath(parent, "real"), vim.fs.joinpath(parent, "linked")
    vim.fn.mkdir(real .. "/plugin", "p")
    vim.fn.writefile({ "# linked" }, real .. "/README.md")
    vim.fn.writefile({ 'vim.cmd("command! Linked echo")' }, real .. "/plugin/linked.lua")
    vim.uv.fs_symlink(real, link)
    vim.cmd.source(link .. "/plugin/linked.lua")

    local path = helptools.build("linked", link)

    vim.api.nvim_del_user_command("Linked")
    vim.fn.delete(parent, "rf")
    t.eq(true, vim.tbl_contains(vim.fn.readfile(path), ":Linked"))
  end)

  t.it("builds a plugin's page when vim.pack installs it", function()
    local dir = vim.fs.joinpath(vim.fn.tempname(), "packed")
    vim.fn.mkdir(dir, "p")
    vim.fn.writefile({ "# packed", "", "Installed by vim.pack." }, dir .. "/README.md")
    helptools.setup()

    vim.api.nvim_exec_autocmds("PackChanged", { data = { kind = "install", spec = { name = "packed" }, path = dir } })

    vim.api.nvim_del_augroup_by_name("pantry.helptools")
    vim.fn.delete(vim.fs.dirname(dir), "rf")
    t.eq({ "packed.txt" }, vim.fn.getcompletion("packed.txt", "help"))
  end)

  t.it("writes only a reference page that links to the author's help when the plugin ships one", function()
    local dir = vim.fs.joinpath(vim.fn.tempname(), "authored")
    vim.fn.mkdir(dir .. "/doc", "p")
    vim.fn.mkdir(dir .. "/plugin", "p")
    vim.fn.writefile({ "# authored", "", "Has its own help." }, dir .. "/README.md")
    vim.fn.writefile({ "*authored.txt*  Written by its author" }, dir .. "/doc/authored.txt")
    vim.fn.writefile({ 'vim.api.nvim_create_user_command("Authored", function() end, {})' }, dir .. "/plugin/a.lua")

    local path = helptools.build("authored", dir)

    vim.fn.delete(vim.fs.dirname(dir), "rf")
    t.eq(
      { "authored-reference.txt", "*authored-reference.txt*  Commands and settings of |authored.txt|" },
      { vim.fs.basename(path), vim.fn.readfile(path)[1] }
    )
  end)

  t.it("deletes the README page when the plugin starts shipping its own help", function()
    local dir = vim.fs.joinpath(vim.fn.tempname(), "grown")
    vim.fn.mkdir(dir .. "/plugin", "p")
    vim.fn.writefile({ "# grown", "", "No help yet." }, dir .. "/README.md")
    local first = helptools.build("grown", dir)
    vim.fn.mkdir(dir .. "/doc", "p")
    vim.fn.writefile({ "*grown.txt*  Help at last" }, dir .. "/doc/grown.txt")

    local second = helptools.build("grown", dir)

    vim.fn.delete(vim.fs.dirname(dir), "rf")
    t.eq({ 0, 1 }, { vim.fn.filereadable(first), vim.fn.filereadable(second) })
  end)

  t.it("lists the functions of a plugin's main module from its source", function()
    local dir = vim.fs.joinpath(vim.fn.tempname(), "sourced.nvim")
    vim.fn.mkdir(dir .. "/lua/sourced", "p")
    vim.fn.writefile({ "# sourced.nvim" }, dir .. "/README.md")
    vim.fn.writefile(
      { "local M = {}", "---Open it.", "function M.open() end", "return M" },
      dir .. "/lua/sourced/init.lua"
    )

    local path = helptools.build("sourced.nvim", dir)

    vim.fn.delete(vim.fs.dirname(dir), "rf")
    local lines = vim.fn.readfile(path)
    t.eq({ "open()", "    Open it." }, vim.list_slice(lines, #lines - 3, #lines - 2))
  end)

  t.it("lists the functions a loaded plugin's module has while it runs", function()
    local dir = vim.fs.joinpath(vim.fn.tempname(), "livefn.nvim")
    vim.fn.mkdir(dir .. "/lua/livefn", "p")
    vim.fn.mkdir(dir .. "/plugin", "p")
    vim.fn.writefile({ "# livefn.nvim" }, dir .. "/README.md")
    vim.fn.writefile(
      { "local M = {}", 'M["gen" .. "erated"] = function() end', "return M" },
      dir .. "/lua/livefn/init.lua"
    )
    vim.fn.writefile({ 'require("livefn")' }, dir .. "/plugin/livefn.lua")
    vim.opt.rtp:append(dir)
    vim.cmd.source(dir .. "/plugin/livefn.lua")

    local path = helptools.build("livefn.nvim", dir)

    vim.opt.rtp:remove(dir)
    package.loaded.livefn = nil
    vim.fn.delete(vim.fs.dirname(dir), "rf")
    local lines = vim.fn.readfile(path)
    t.eq("generated(…)", lines[#lines - 2])
  end)
end)
