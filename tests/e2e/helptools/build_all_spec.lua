local t = require("test.testutil")

local helptools = require("pantry.helptools")

local made = {}

local plugin_at = function(parent, name, folders)
  local dir = vim.fs.joinpath(parent, name)
  vim.fn.mkdir(dir, "p")
  vim.fn.writefile({ "# " .. name, "", "A plugin." }, dir .. "/README.md")
  for _, folder in ipairs(folders or { "plugin" }) do
    vim.fn.mkdir(vim.fs.joinpath(dir, folder), "p")
  end
  vim.opt.rtp:append(dir)
  made[#made + 1] = dir
  return dir
end

local built_names = function(built)
  return vim
    .iter(built)
    :map(function(path)
      local name = vim.fs.basename(path):gsub("%.txt$", "")
      return vim.startswith(name, "fake") and name or nil
    end)
    :totable()
end

t.describe("helptools build_all", function()
  require("tests.helpers.helptools_data")()

  local root

  t.before_each(function()
    root = vim.fn.tempname()
  end)

  t.after_each(function()
    for _, dir in ipairs(made) do
      vim.opt.rtp:remove(dir)
    end
    made = {}
    vim.fn.delete(root, "rf")
  end)

  t.it("builds a page for each plugin on the runtimepath", function()
    plugin_at(root, "fake-alpha")
    plugin_at(root, "fake-beta", { "lua" })

    local built = helptools.build_all()

    t.eq({ "fake-alpha", "fake-beta" }, built_names(built))
  end)

  t.it("skips a folder under $VIMRUNTIME", function()
    local runtime = vim.env.VIMRUNTIME
    vim.env.VIMRUNTIME = vim.fs.joinpath(root, "runtime")
    plugin_at(vim.fs.joinpath(root, "runtime", "pack", "dist", "opt"), "fake-netrw")

    local built = helptools.build_all()

    vim.env.VIMRUNTIME = runtime
    t.eq({}, built_names(built))
  end)

  t.it("skips a folder with neither a lua nor a plugin folder", function()
    plugin_at(root, "fake-notes", {})

    t.eq({}, built_names(helptools.build_all()))
  end)

  t.it("skips the repository Neovim was opened in, where the plugin is being written", function()
    local dir = plugin_at(root, "fake-dev")
    vim.fn.mkdir(dir .. "/.git", "p")
    local cwd = vim.fn.getcwd()
    vim.fn.chdir(dir .. "/plugin")

    local built = helptools.build_all()

    vim.fn.chdir(cwd)
    t.eq({}, built_names(built))
  end)
end)
