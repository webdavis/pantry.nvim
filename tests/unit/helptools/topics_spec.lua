local t = require("test.testutil")

local topics = require("pantry.helptools.core.topics")

local heading = function(text, tag)
  return text .. (" "):rep(78 - #text - #tag) .. tag
end

t.describe("helptools topics", function()
  t.it("gives each heading tag with its plugin, section, file and line", function()
    local page = {
      file = "/help/doc/oil.nvim.txt",
      lines = { "", ("="):rep(78), heading("Options", "*oil.nvim-options*"), "", "text" },
    }

    t.eq({
      { tag = "oil.nvim-options", plugin = "oil.nvim", section = "Options", file = "/help/doc/oil.nvim.txt", line = 3 },
    }, topics({ page }))
  end)

  t.it("takes the section from the next line when the tag sits on a line of its own", function()
    local text = "Configure the file explorer to show hidden files and folders"
    local tag = "*oil.nvim-configure-the-file-explorer-to-show-hidden-files-and-folders*"
    local page = { file = "/help/doc/oil.nvim.txt", lines = { (" "):rep(78 - #tag) .. tag, text } }

    t.eq({ text, 1 }, { topics({ page })[1].section, topics({ page })[1].line })
  end)

  t.it("gives the page's own tag, and names the plugin of a reference page", function()
    local page = {
      file = "/help/doc/oil.nvim-reference.txt",
      lines = { "*oil.nvim-reference.txt*  Commands and settings of |oil.txt|" },
    }

    t.eq({
      {
        tag = "oil.nvim-reference.txt",
        plugin = "oil.nvim",
        section = "Commands and settings of |oil.txt|",
        file = "/help/doc/oil.nvim-reference.txt",
        line = 1,
      },
    }, topics({ page }))
  end)
end)
