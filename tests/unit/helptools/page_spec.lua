local t = require("test.testutil")

local page = require("pantry.helptools.core.page")

local ports = function(settings, overrides)
  return vim.tbl_extend("force", {
    readme = function()
      return "# oil.nvim\n\nA file explorer.\n"
    end,
    commands = function()
      return { { name = "Oil" } }
    end,
    author = function()
      return nil
    end,
    settings = function()
      return settings
    end,
    functions = function()
      return {}
    end,
  }, overrides or {})
end

local tail_of = function(lines, from, to)
  return vim.list_slice(lines, from, to)
end

t.describe("helptools page", function()
  t.it("follows the README page with the plugin's commands and settings", function()
    local lines = page(ports({
      { path = "columns", default = { "icon" }, type = "list" },
      { path = "on_attach", default = "function", type = "function" },
      { path = "view.show_hidden", default = false, type = "boolean" },
    }))("oil.nvim")

    t.eq({
      "",
      ("="):rep(78),
      "Commands" .. (" "):rep(51) .. "*oil.nvim-commands*",
      "",
      ":Oil",
      "",
      ("="):rep(78),
      "Settings" .. (" "):rep(51) .. "*oil.nvim-settings*",
      "",
      'columns   = { "icon" }',
      "on_attach = function",
      "",
      "view",
      "  view.show_hidden = false",
      "",
      "vim:tw=78:ts=8:ft=help:norl:",
    }, tail_of(lines, 6))
  end)

  t.it("writes each parent's settings under it, with their values aligned and their full paths", function()
    local lines = page(ports({
      { path = "float.border", default = "rounded", type = "string" },
      { path = "float.win.blend", default = 0, type = "number" },
      { path = "float.padding", default = 2, type = "number" },
    }))("oil.nvim")

    t.eq({
      "float",
      '  float.border  = "rounded"',
      "  float.padding = 2",
      "",
      "float.win",
      "  float.win.blend = 0",
    }, tail_of(lines, #lines - 7, #lines - 2))
  end)

  t.it("has no settings section for a plugin whose defaults cannot be read", function()
    local lines = page(ports(nil))("oil.nvim")

    t.eq({ ":Oil", "", "vim:tw=78:ts=8:ft=help:norl:" }, tail_of(lines, #lines - 2))
  end)

  t.it("has no commands section for a plugin without commands", function()
    local lines = page(ports(nil, {
      commands = function()
        return {}
      end,
    }))("oil.nvim")

    t.eq({ "A file explorer.", "", "vim:tw=78:ts=8:ft=help:norl:" }, tail_of(lines, #lines - 2))
  end)

  t.it("tags its section with -list when the README already has that section's tag", function()
    local lines = page(ports({}, {
      readme = function()
        return "# oil.nvim\n\n## Commands\n\nRun it.\n"
      end,
    }))("oil.nvim")

    local tags = vim
      .iter(lines)
      :map(function(line)
        return line:match("(%*oil%.nvim%-%S+%*)$")
      end)
      :totable()
    t.eq({ "*oil.nvim-commands*", "*oil.nvim-commands-list*", "*oil.nvim-settings*" }, tags)
  end)

  t.it("puts a value too long for the line on its own indented line under its path", function()
    local long = ("x"):rep(80)

    local lines = page(ports({ { path = "format", default = long, type = "string" } }))("oil.nvim")

    t.eq({ "format =", '    "' .. long .. '"' }, tail_of(lines, #lines - 3, #lines - 2))
  end)

  t.it("links to the author's own help page in place of the README when the plugin ships one", function()
    local lines = page(ports(nil, {
      author = function()
        return "oil.txt"
      end,
    }))("oil.nvim")

    t.eq({
      "*oil.nvim-reference.txt*  Commands and settings of |oil.txt|",
      "",
      ("="):rep(78),
      "Commands" .. (" "):rep(51) .. "*oil.nvim-commands*",
      "",
      ":Oil",
      "",
      "vim:tw=78:ts=8:ft=help:norl:",
    }, lines)
  end)

  t.it("ends with the plugin's functions, a blank line apart, with their parameters and notes", function()
    local lines = page(ports(nil, {
      functions = function()
        return {
          { name = "open", args = "dir, opts", note = "Open a folder." },
          { name = "close", args = "" },
          { name = "toggle" },
        }
      end,
    }))("oil.nvim")

    t.eq({
      ("="):rep(78),
      "Functions" .. (" "):rep(49) .. "*oil.nvim-functions*",
      "",
      "open(dir, opts)",
      "    Open a folder.",
      "",
      "close()",
      "",
      "toggle(…)",
      "",
      "vim:tw=78:ts=8:ft=help:norl:",
    }, tail_of(lines, #lines - 10))
  end)
end)
