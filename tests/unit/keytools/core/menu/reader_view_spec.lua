local t = require("test.testutil")
local Reader = require("tests.helpers.keytools_reader")

local make_sut, mapping = Reader.make_sut, Reader.mapping

t.describe("keytools reader view", function()
  t.it("tells the menu the keys pressed so far and the name of the group they open", function()
    local trail = {}
    local reader = make_sut(
      { mapping("n", { "<Space>", "h" }, { desc = "Harpoon" }), mapping("n", { "<Space>", "h", "a" }) },
      { "h", "<BS>", "<Esc>" },
      {
        show = function(_, keys, name)
          trail[#trail + 1] = { table.concat(keys, " "), name }
        end,
      }
    )

    reader.follow("n", "<Space>")

    t.eq({ { "<Space>", "leader" }, { "<Space> h", "Harpoon" }, { "<Space>", "leader" } }, trail)
  end)

  t.it("names a group as the groups option names its prefix, in the header and in its row above", function()
    local shown = {}
    local reader = make_sut({ mapping("n", { "<Space>", "g", "b" }) }, { "g", "<Esc>" }, {
      groups = { ["<Space>g"] = "git" },
      show = function(rows, _, name)
        shown[#shown + 1] = { rows[1].desc, name }
      end,
    })

    reader.follow("n", "<Space>")

    t.eq({ { "git", "leader" }, { nil, "git" } }, shown)
  end)

  t.it("gives a row the icon of its keys, or else of the nearest prefix the icons option names", function()
    local icons = {}
    local reader = make_sut(
      { mapping("n", { "<Space>", "g", "b" }), mapping("n", { "<Space>", "g", "c" }), mapping("n", { "<Space>", "a" }) },
      { "g", "<Esc>" },
      {
        icons = { ["<Space>g"] = { "G", "KeytoolsIconGit" }, ["<Space>gc"] = { "C" } },
        show = function(rows)
          icons[#icons + 1] = vim.tbl_map(function(row)
            return { row.key, row.icon }
          end, rows)
        end,
      }
    )

    reader.follow("n", "<Space>")

    t.eq({
      { { "a" }, { "g", { "G", "KeytoolsIconGit" } } },
      { { "b", { "G", "KeytoolsIconGit" } }, { "c", { "C" } } },
    }, icons)
  end)

  t.it("scrolls the rows a page down with <C-D> and up with <C-U>, and passes neither on", function()
    local pages = {}
    local reader, log = make_sut({ mapping("n", { "<Space>", "a" }) }, { "<C-D>", "<C-D>", "<C-U>", "<Esc>" }, {
      show = function(_, _, _, view)
        pages[#pages + 1] = view.page
      end,
    })

    reader.follow("n", "<Space>")

    t.eq({ { 0, 1, 2, 1 }, { { hide = true } } }, { pages, log })
  end)

  t.it(
    "filters with what is typed after /, and leaves the filter on escape or on backspace once it is empty",
    function()
      local filters = {}
      local typed = { "/", "a", "d", "<BS>", "<BS>", "<BS>", "/", "x", "<Esc>", "<Esc>" }
      local reader, log = make_sut({ mapping("n", { "<Space>", "a" }, { desc = "Add" }) }, typed, {
        show = function(_, _, _, view)
          filters[#filters + 1] = view.filter or false
        end,
      })

      reader.follow("n", "<Space>")

      t.eq({ { false, "", "a", "ad", "a", "", false, "", "x", false }, { { hide = true } } }, { filters, log })
    end
  )
end)
