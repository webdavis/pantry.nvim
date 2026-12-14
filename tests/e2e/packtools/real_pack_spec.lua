local t = require("test.testutil")
local Helpers = require("tests.helpers")
local repos = require("tests.helpers.packtools_repos")
local n = Helpers.n
local eq = t.eq

local repository = repos.repository

local sourced = function(name)
  return { ("vim.g.real_pack = vim.list_extend(vim.g.real_pack or {}, { %q })"):format(name) }
end

local setup = function(plugins)
  n.exec_lua([[require("pantry.packtools").setup({ plugins = ... })]], plugins)
end

local split = function(path)
  n.command("split " .. vim.fn.fnameescape(path))
end

local sourced_so_far = function()
  return n.exec_lua("return vim.g.real_pack")
end

t.describe("packtools through the real vim.pack", function()
  local home

  t.before_each(function()
    home = repos.home()
    repos.start(home)
  end)

  t.after_each(function()
    vim.fn.delete(home, "rf")
  end)

  t.it("leaves an event plugin unsourced and off the path until its trigger fires", function()
    local repo = repository(home, "real_event", { ["plugin/real_event.lua"] = sourced("plugin") })

    setup({ { src = repo, when = { event = "User", pattern = "RealPackGo" } } })
    local before = {
      sourced_so_far(),
      n.exec_lua(
        "return vim.tbl_contains(vim.opt.runtimepath:get(), ...)",
        home .. "/data/nvim/site/pack/core/opt/real_event"
      ),
    }
    n.exec_lua([[vim.api.nvim_exec_autocmds("User", { pattern = "RealPackGo" })]])

    eq({ { vim.NIL, false }, { "plugin" } }, { before, sourced_so_far() })
  end)

  t.it("detects the file type of a plugin that waits for that file type", function()
    local repo = repository(home, "realft", {
      ["ftdetect/realft.vim"] = {
        "let g:real_pack = get(g:, 'real_pack', []) + ['ftdetect']",
        "autocmd BufRead,BufNewFile *.realft setfiletype realft",
      },
      ["plugin/realft.lua"] = sourced("plugin"),
    })

    setup({ { src = repo, when = { event = "FileType", pattern = "realft" } } })
    split(home .. "/note.realft")

    eq({ "ftdetect", "plugin" }, sourced_so_far())
  end)

  t.it("runs a file plugin's autocommands once on the file that wakes it", function()
    local repo = repository(home, "realfile", {
      ["plugin/realfile.lua"] = {
        sourced("plugin")[1],
        "local group = vim.api.nvim_create_augroup('RealPackFile', {})",
        "for _, event in ipairs({ 'BufReadPost', 'FileType' }) do",
        "  vim.api.nvim_create_autocmd(event, { group = group, callback = function()",
        "    vim.g.real_pack = vim.list_extend(vim.g.real_pack, { event })",
        "  end })",
        "end",
      },
    })
    vim.fn.writefile({}, home .. "/note.txt")

    setup({ { src = repo, when = { event = "BufReadPre", pattern = "*.txt" } } })
    split(home .. "/note.txt")

    eq({ "plugin", "FileType", "BufReadPost" }, sourced_so_far())
  end)

  t.it("applies a late plugin's ftplugin and indent files to a file already open", function()
    local repo = repository(home, "realindent", {
      ["plugin/realindent.lua"] = sourced("plugin"),
      ["ftplugin/text.lua"] = sourced("ftplugin"),
      ["indent/text.lua"] = sourced("indent"),
    })
    vim.fn.writefile({}, home .. "/note.txt")
    split(home .. "/note.txt")

    setup({ repo })

    eq({ "plugin", "ftplugin", "indent" }, sourced_so_far())
  end)
end)
