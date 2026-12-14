local t = require("test.testutil")

local make_sut = function()
  return require("pantry.packtools")
end

local git = function(cwd, ...)
  local done = vim.system({ "git", "-c", "user.name=t", "-c", "user.email=t@t", ... }, { cwd = cwd }):wait()
  assert(done.code == 0, done.stderr)
end

local isolated_pack = function()
  local made = vim.fn.tempname()
  vim.fn.mkdir(made, "p")
  local home = vim.uv.fs_realpath(made)
  local env = {
    XDG_DATA_HOME = home .. "/data",
    XDG_CONFIG_HOME = home .. "/config",
    GIT_CONFIG_GLOBAL = "/dev/null",
    GIT_CONFIG_NOSYSTEM = "1",
  }
  local saved = { env = {}, packpath = vim.o.packpath, runtimepath = vim.o.runtimepath }
  for name, value in pairs(env) do
    saved.env[name] = vim.env[name] or vim.NIL
    vim.env[name] = value
  end
  vim.opt.packpath:prepend(home .. "/data/nvim/site")
  return home, saved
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

t.describe("packtools through the real vim.pack", function()
  local home, saved, names

  t.before_each(function()
    home, saved = isolated_pack()
    names = {}
  end)

  t.after_each(function()
    make_sut().disable()
    for _, buffer in ipairs(vim.api.nvim_list_bufs()) do
      if vim.startswith(vim.api.nvim_buf_get_name(buffer), home) then
        vim.api.nvim_buf_delete(buffer, { force = true })
      end
    end
    vim.api.nvim_exec_autocmds("SafeState", { modeline = false })
    vim.api.nvim_clear_autocmds({ group = "filetypedetect", pattern = "*.realft" })
    pcall(vim.pack.del, names, { force = true })
    for name, value in pairs(saved.env) do
      vim.env[name] = value ~= vim.NIL and value or nil
    end
    vim.o.packpath = saved.packpath
    vim.o.runtimepath = saved.runtimepath
    vim.g.real_pack = nil
    vim.fn.delete(home, "rf")
  end)

  t.it("leaves an event plugin unsourced and off the path until its trigger fires", function()
    names = { "real_event" }
    local repo = repository(home, "real_event", { ["plugin/real_event.lua"] = sourced("plugin") })

    make_sut().setup({ plugins = { { src = repo, when = { event = "User", pattern = "RealPackGo" } } } })
    local before = {
      vim.g.real_pack,
      vim.tbl_contains(vim.opt.runtimepath:get(), home .. "/data/nvim/site/pack/core/opt/real_event"),
    }
    vim.api.nvim_exec_autocmds("User", { pattern = "RealPackGo" })

    t.eq({ { nil, false }, { "plugin" } }, { before, vim.g.real_pack })
  end)

  t.it("detects the file type of a plugin that waits for that file type", function()
    names = { "realft" }
    local repo = repository(home, "realft", {
      ["ftdetect/realft.vim"] = {
        "let g:real_pack = get(g:, 'real_pack', []) + ['ftdetect']",
        "autocmd BufRead,BufNewFile *.realft setfiletype realft",
      },
      ["plugin/realft.lua"] = sourced("plugin"),
    })

    make_sut().setup({ plugins = { { src = repo, when = { event = "FileType", pattern = "realft" } } } })
    vim.cmd.split(vim.fn.fnameescape(home .. "/note.realft"))

    t.eq({ "ftdetect", "plugin" }, vim.g.real_pack)
  end)

  t.it("runs a file plugin's autocommands once on the file that wakes it", function()
    names = { "realfile" }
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
    t.finally(function()
      vim.api.nvim_del_augroup_by_name("RealPackFile")
    end)

    make_sut().setup({ plugins = { { src = repo, when = { event = "BufReadPre", pattern = "*.txt" } } } })
    vim.fn.writefile({}, home .. "/note.txt")
    vim.cmd.split(vim.fn.fnameescape(home .. "/note.txt"))

    t.eq({ "plugin", "FileType", "BufReadPost" }, vim.g.real_pack)
  end)

  t.it("applies a late plugin's ftplugin and indent files to a file already open", function()
    names = { "realindent" }
    local repo = repository(home, "realindent", {
      ["plugin/realindent.lua"] = sourced("plugin"),
      ["ftplugin/text.lua"] = sourced("ftplugin"),
      ["indent/text.lua"] = sourced("indent"),
    })
    vim.fn.writefile({}, home .. "/note.txt")
    vim.cmd.split(vim.fn.fnameescape(home .. "/note.txt"))

    make_sut().setup({ plugins = { repo } })

    t.eq({ "plugin", "ftplugin", "indent" }, vim.g.real_pack)
  end)
end)
