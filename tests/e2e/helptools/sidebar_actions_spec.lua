local t = require("test.testutil")

local helptools = require("pantry.helptools")
local unpin_windows = require("tests.helpers.unpin_windows")
local open_sidebar = require("pantry.helptools.adapters.sidebar_window")

t.describe("helptools sidebar actions", function()
  local saved, home, page, opened, config

  t.before_each(function()
    saved, home, opened = vim.env.XDG_STATE_HOME, vim.fn.tempname(), {}
    vim.env.XDG_STATE_HOME = home
    local doc = vim.fs.joinpath(home, "rtp", "doc")
    vim.fn.mkdir(doc, "p")
    vim.fn.writefile({ "*demo.txt*", "Settings     *demo-settings*", "  float.border = 'rounded'" }, doc .. "/demo.txt")
    config = vim.fs.joinpath(home, "demo.lua")
    vim.fn.writefile({ 'require("demo").setup({', "  float = { border = 'none' },", "})" }, config)
    vim.cmd.helptags(doc)
    vim.opt.runtimepath:append(vim.fs.joinpath(home, "rtp"))
    vim.cmd("help demo.txt | only")
    page = vim.api.nvim_get_current_win()
    vim.api.nvim_win_set_cursor(page, { 3, 0 })
  end)

  t.after_each(function()
    unpin_windows()
    vim.cmd("silent! tabonly | silent! helpclose | silent! only")
    vim.env.XDG_STATE_HOME = saved
    vim.fn.delete(home, "rf")
  end)

  local sidebar = function()
    return open_sidebar(helptools.store(), {
      config_files = function()
        return { { path = config, lines = vim.fn.readfile(config) } }
      end,
      web = function(plugin)
        return plugin == "demo" and { issues = "https://github.com/me/demo/issues" } or nil
      end,
      open = function(kind, web)
        opened[#opened + 1] = { kind, web[kind] }
      end,
    })
  end

  t.it("says what the page's cursor is on and copies that setting with its value with y", function()
    local pane = sidebar()
    local lines = vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(pane), 0, -1, false)
    vim.api.nvim_set_current_win(pane)
    vim.api.nvim_feedkeys("y", "x", false)

    t.eq({ true, "float.border = 'rounded'" }, {
      vim.tbl_contains(lines, "setting  float.border"),
      vim.fn.getreg('"'),
    })
  end)

  t.it("opens the owner's config where it sets the setting with gc", function()
    vim.api.nvim_set_current_win(sidebar())
    vim.api.nvim_feedkeys("gc", "x", false)

    t.eq(
      { vim.uv.fs_realpath(config), 2 },
      { vim.uv.fs_realpath(vim.api.nvim_buf_get_name(0)), vim.api.nvim_win_get_cursor(0)[1] }
    )
  end)

  t.it("hands the plugin's issues to the web port with gi", function()
    vim.api.nvim_set_current_win(sidebar())
    vim.api.nvim_feedkeys("gi", "x", false)

    t.eq({ { "issues", "https://github.com/me/demo/issues" } }, opened)
  end)

  t.it("leaves gc alone where the cursor is not on a setting", function()
    vim.api.nvim_win_set_cursor(page, { 1, 0 })
    vim.api.nvim_set_current_win(sidebar())
    vim.api.nvim_feedkeys("gc", "x", false)

    t.eq(1, #vim.api.nvim_list_tabpages())
  end)
end)
