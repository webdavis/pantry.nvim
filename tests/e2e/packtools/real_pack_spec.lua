local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local eq = t.eq

local git = function(cwd, ...)
  local done = vim
    .system({ "git", "-c", "user.name=t", "-c", "user.email=t@t", ... }, {
      cwd = cwd,
      env = { GIT_CONFIG_GLOBAL = "/dev/null", GIT_CONFIG_NOSYSTEM = "1" },
    })
    :wait()
  assert(done.code == 0, done.stderr)
end

local repository = function(home, name, files)
  local repo = home .. "/repos/" .. name
  for path, lines in pairs(files) do
    vim.fn.mkdir(vim.fs.dirname(repo .. "/" .. path), "p")
    vim.fn.writefile(lines, repo .. "/" .. path)
  end
  git(repo, "init", "-q")
  git(repo, "add", ".")
  git(repo, "commit", "-q", "-m", "plugin")
  return repo
end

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
    local made = vim.fn.tempname()
    vim.fn.mkdir(made, "p")
    home = vim.uv.fs_realpath(made)
    n.clear({
      args = { "-u", "scripts/minimal_init.lua" },
      env = {
        XDG_DATA_HOME = home .. "/data",
        XDG_CONFIG_HOME = home .. "/config",
        XDG_STATE_HOME = home .. "/state",
        GIT_CONFIG_GLOBAL = "/dev/null",
        GIT_CONFIG_NOSYSTEM = "1",
      },
    })
    n.exec_lua("vim.opt.packpath:prepend(...)", home .. "/data/nvim/site")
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
