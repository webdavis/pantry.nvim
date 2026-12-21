local t = require("test.testutil")

local readme_page = require("pantry.helptools.core.readme_page")

local page_of = function(markdown)
  return readme_page({ plugin = "oil.nvim", markdown = markdown })
end

local OIL_README = [==[
# oil.nvim

A [vim-vinegar](https://github.com/tpope/vim-vinegar) like file explorer that lets you edit your filesystem like a normal Neovim buffer.

https://user-images.githubusercontent.com/506791/209727111-6b4a11f4-634a-4efa-9461-80e9717cea94.mp4

<!-- TOC -->

- [Requirements](#requirements)
- [Installation](#installation)
- [Quick start](#quick-start)
- [Options](#options)
- [Adapters](#adapters)
- [Recipes](#recipes)
- [Third-party extensions](#third-party-extensions)
- [API](#api)
- [FAQ](#faq)

<!-- /TOC -->

## Requirements

- Neovim 0.10+ (for older versions, use a [nvim-0.x branch](https://github.com/stevearc/oil.nvim/branches))
- Icon provider plugin (optional)
  - [mini.icons](https://github.com/nvim-mini/mini.nvim/blob/main/readmes/mini-icons.md) for file and folder icons
  - [nvim-web-devicons](https://github.com/nvim-tree/nvim-web-devicons) for file icons

## Installation

oil.nvim supports all the usual plugin managers

<details>
  <summary>lazy.nvim</summary>

```lua
{
  'stevearc/oil.nvim',
  ---@module 'oil'
  ---@type oil.SetupOpts
  opts = {},
  -- Optional dependencies
  dependencies = { { "nvim-mini/mini.icons", opts = {} } },
  -- dependencies = { "nvim-tree/nvim-web-devicons" }, -- use if you prefer nvim-web-devicons
  -- Lazy loading is not recommended because it is very tricky to make it work correctly in all situations.
  lazy = false,
}
```

</details>

<details>
  <summary>Packer</summary>

```lua
require("packer").startup(function()
  use({
    "stevearc/oil.nvim",
    config = function()
      require("oil").setup()
    end,
]==]

t.describe("helptools readme page", function()
  t.it("opens with the file's tag and the README's first paragraph as its description", function()
    local page = page_of("# oil.nvim\n\nA file explorer\nlike a buffer.\n\nMore text.\n")

    t.eq("*oil.nvim.txt*  A file explorer like a buffer.", page[1])
  end)

  t.it("takes the title as the description when the README has no paragraph", function()
    local page = page_of("# oil.nvim\n\n## Install\n")

    t.eq("*oil.nvim.txt*  oil.nvim", page[1])
  end)

  t.it("writes the description without the README's markup", function()
    local page = page_of(
      "# oil.nvim\n\n[![CI](https://x.io/ci.svg)](https://x.io/ci)\nA [vim-vinegar](https://x.io) **explorer**.\n"
    )

    t.eq("*oil.nvim.txt*  A vim-vinegar <https://x.io> explorer.", page[1])
  end)

  t.it("cuts the description at a word so the first line fits 78 columns", function()
    local page = page_of("# oil.nvim\n\n" .. ("word "):rep(20) .. "\n")

    t.eq("*oil.nvim.txt*  " .. ("word "):rep(11) .. "word", page[1])
  end)

  t.it("turns a heading into a help heading with a tag of its lowercase words at the right edge", function()
    local page = page_of("Intro.\n\n### Quick Start, again!\n")

    t.eq(true, vim.tbl_contains(page, "Quick Start, again!" .. (" "):rep(31) .. "*oil.nvim-quick-start-again*"))
  end)

  t.it("numbers a tag that an earlier heading already took from 1, as GitHub does", function()
    local page = page_of("### Setup\n\n### Setup\n\n### Setup\n")

    local tags = vim
      .iter(page)
      :map(function(line)
        return line:match("(%*oil%.nvim%-.*%*)$")
      end)
      :totable()
    t.eq({ "*oil.nvim-setup*", "*oil.nvim-setup-1*", "*oil.nvim-setup-2*" }, tags)
  end)

  t.it("does not link to a heading inside an HTML comment", function()
    local page = page_of("Intro.\n\n- [Hidden](#hidden)\n\n<!--\n## Hidden\n-->\n")

    t.eq("- Hidden", page[4])
  end)

  t.it("draws a rule above a level 1 or 2 heading and none above a deeper one", function()
    local page = page_of("Intro.\n\n## Install\n\n### Packer\n")

    t.eq({ "", ("="):rep(78), "Install", "", "Packer" }, {
      page[3],
      page[4],
      page[5]:match("^%S+"),
      page[6],
      page[7]:match("^%S+"),
    })
  end)

  t.it("gives a heading that only repeats the plugin's name no tag of its own", function()
    local page = page_of("# oil.nvim\n\nIntro.\n")

    t.eq({ ("="):rep(78), "oil.nvim" }, { page[2], page[3] })
  end)

  t.it("puts the tag right-aligned on the line above a heading too long to share a line with it", function()
    local text = "Configure the file explorer to show hidden files and folders"

    local page = page_of("### " .. text .. "\n")

    local tag = "*oil.nvim-configure-the-file-explorer-to-show-hidden-files-and-folders*"
    t.eq({ (" "):rep(7) .. tag, text }, { page[2], page[3] })
  end)

  t.it("turns a fenced code block into an indented help code block in its language", function()
    local page = page_of("Intro.\n\n```lua\nlocal x = 1\n\n# not a heading\n```\n")

    t.eq({ ">lua", "    local x = 1", "", "    # not a heading", "<" }, vim.list_slice(page, 4, 8))
  end)

  t.it("writes a link as its text followed by its address", function()
    local page = page_of("Intro.\n\nSee [vim-vinegar](https://github.com/tpope/vim-vinegar) too.\n")

    t.eq("See vim-vinegar <https://github.com/tpope/vim-vinegar> too.", page[4])
  end)

  t.it("turns a link to a heading of the README into a help link to that heading's tag", function()
    local page = page_of("Intro.\n\n- [Quick start](#quick-start)\n\n## Quick start\n")

    t.eq("- |oil.nvim-quick-start|", page[4])
  end)

  t.it("keeps only the text of a link to a heading the README does not have", function()
    local page = page_of("Intro.\n\n- [Gone](#gone)\n\n## Quick start\n")

    t.eq("- Gone", page[4])
  end)

  t.it("drops an image", function()
    local page = page_of("Intro.\n\nSee ![screenshot](shot.png) here.\n")

    t.eq("See here.", page[4])
  end)

  t.it("drops HTML tags, and the lines that held nothing else", function()
    local page =
      page_of("Intro.\n\n<details>\n<summary>lazy.nvim</summary>\n<p>Some <b>bold</b> text.</p>\n</details>\n")

    t.eq({ "lazy.nvim", "Some bold text.", "" }, vim.list_slice(page, 4, 6))
  end)

  t.it("drops HTML comments, also those over several lines", function()
    local page = page_of("Intro.\n\n<!-- TOC -->\nKept.\n<!--\n\nhidden\n-->\nAlso kept.\n")

    t.eq({ "Kept.", "Also kept.", "" }, vim.list_slice(page, 4, 6))
  end)

  t.it("drops a line of badges", function()
    local page = page_of(
      "Intro.\n\n[![CI](https://x.io/ci.svg)](https://x.io/ci) [![Rocks](https://x.io/r.svg)](https://x.io/r)\nKept.\n"
    )

    t.eq({ "Kept.", "" }, vim.list_slice(page, 4, 5))
  end)

  t.it("writes bold text as plain text", function()
    local page = page_of("Intro.\n\nUse **two words** here.\n")

    t.eq("Use two words here.", page[4])
  end)

  t.it("leaves inline code as it is written", function()
    local page = page_of("Intro.\n\nMap `<CR>` to `**open**`, see [`setup()`](https://x.io).\n")

    t.eq("Map `<CR>` to `**open**`, see `setup()` <https://x.io>.", page[4])
  end)

  t.it("wraps a long line at 78 columns under the start of its list item", function()
    local words = ("word "):rep(20)

    local page = page_of("Intro.\n\n- " .. words .. "\n")

    t.eq({ "- " .. ("word "):rep(14) .. "word", "  " .. ("word "):rep(4) .. "word" }, vim.list_slice(page, 4, 5))
  end)

  t.it("keeps a table row on one line, however wide", function()
    local row = "| `<CR>` | " .. ("word "):rep(20) .. "|"

    local page = page_of("Intro.\n\n" .. row .. "\n")

    t.eq({ row, "" }, vim.list_slice(page, 4, 5))
  end)

  t.it("drops the README's markup in a table row", function()
    local page = page_of("Intro.\n\n| [a](https://x.io) | **b** |\n")

    t.eq("| a <https://x.io> | b |", page[4])
  end)

  t.it("takes away the indent of text inside an HTML tag", function()
    local page = page_of("Intro.\n\n<details>\n  <summary>lazy.nvim</summary>\n</details>\n")

    t.eq("lazy.nvim", page[4])
  end)

  t.it("ends with the modeline of a help file", function()
    local page = page_of("Intro.\n")

    t.eq("vim:tw=78:ts=8:ft=help:norl:", page[#page])
  end)

  t.it("turns the start of oil.nvim's README into a help page", function()
    local page = page_of(OIL_README)

    t.eq({
      "*oil.nvim.txt*  A vim-vinegar <https://github.com/tpope/vim-vinegar> like file",
      ("="):rep(78),
      "oil.nvim",
      "",
      "A vim-vinegar <https://github.com/tpope/vim-vinegar> like file explorer that",
      "lets you edit your filesystem like a normal Neovim buffer.",
      "",
      "https://user-images.githubusercontent.com/506791/209727111-6b4a11f4-634a-4efa-9461-80e9717cea94.mp4",
      "",
      "- |oil.nvim-requirements|",
      "- |oil.nvim-installation|",
      "- Quick start",
      "- Options",
      "- Adapters",
      "- Recipes",
      "- Third-party extensions",
      "- API",
      "- FAQ",
      "",
      ("="):rep(78),
      "Requirements                                           *oil.nvim-requirements*",
      "",
      "- Neovim 0.10+ (for older versions, use a nvim-0.x branch",
      "  <https://github.com/stevearc/oil.nvim/branches>)",
      "- Icon provider plugin (optional)",
      "  - mini.icons",
      "    <https://github.com/nvim-mini/mini.nvim/blob/main/readmes/mini-icons.md>",
      "    for file and folder icons",
      "  - nvim-web-devicons <https://github.com/nvim-tree/nvim-web-devicons> for",
      "    file icons",
      "",
      ("="):rep(78),
      "Installation                                           *oil.nvim-installation*",
      "",
      "oil.nvim supports all the usual plugin managers",
      "",
      "lazy.nvim",
      "",
      ">lua",
      "    {",
      "      'stevearc/oil.nvim',",
    }, vim.list_slice(page, 1, 41))
  end)

  t.it("never leaves two blank lines in a row outside code", function()
    local page = page_of("Intro.\n\n<!-- dropped -->\n\nNext.\n\n```\na\n\n\nb\n```\n")

    t.eq({ "Intro.", "", "Next.", "", ">", "    a", "", "", "    b", "<" }, vim.list_slice(page, 2, 11))
  end)
end)
