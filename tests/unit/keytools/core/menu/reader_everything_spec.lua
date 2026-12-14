local t = require("test.testutil")
local Reader = require("tests.helpers.keytools_reader")

local make_sut, mapping = Reader.make_sut, Reader.mapping

local trail_of = function(records, typed)
  local trail = {}
  local reader, log = make_sut(records, typed, {
    show = function(rows, keys, name)
      trail[#trail + 1] = {
        table.concat(keys),
        name,
        table.concat(vim.tbl_map(function(row)
          return row.key
        end, rows)),
      }
    end,
  })
  return reader, trail, log
end

t.describe("keytools reader for every key", function()
  t.it("shows every first key at once, goes down into a group and back up with backspace", function()
    local reader, trail, log = trail_of(
      { mapping("n", { "<Space>", "a" }), mapping("n", { "x" }) },
      { "<Space>", "<BS>", "<BS>" }
    )

    reader.follow("n", nil)

    t.eq({
      { "", "all keys", "<Space>x" },
      { "<Space>", "leader", "a" },
      { "", "all keys", "<Space>x" },
    }, trail)
    t.eq({ hide = true }, log[#log])
  end)

  t.it("puts a first key only this file has in its part, then the user's keys, then Neovim's own", function()
    local shown
    local records = {
      Reader.own("n", { "x" }),
      mapping("n", { "<Space>", "a" }),
      mapping("n", { "g", "d" }, { buffer = 1 }),
      Reader.own("n", { "g", "g" }),
      mapping("n", { "<C-k>" }, { buffer = 1 }),
    }
    local reader = make_sut(records, { "<Esc>" }, {
      key_table = function(mode)
        return {
          follow = function(prefix)
            return require("pantry.keytools.core.keys").table(records).follow(mode, prefix, 1)
          end,
        }
      end,
      show = function(rows)
        shown = vim.tbl_map(function(row)
          return row.key .. " " .. row.part
        end, rows)
      end,
    })

    reader.follow("n", nil)

    t.eq({ "<C-k> file", "<Space> yours", "g yours", "x neovim" }, shown)
  end)

  t.it("counts the mappings Neovim sets by default as its own, and leaves out keys nobody can type", function()
    local shown
    local reader = make_sut(
      { mapping("n", { "Y" }, { owner = "neovim" }), mapping("n", { "<Plug>", "x" }) },
      { "<Esc>" },
      {
        show = function(rows)
          shown = vim.tbl_map(function(row)
            return row.key .. " " .. row.part
          end, rows)
        end,
      }
    )

    reader.follow("n", nil)

    t.eq({ "Y neovim" }, shown)
  end)

  t.it("offers every key at every level to the filter, each written with its whole sequence", function()
    local reader, trail = trail_of(
      { mapping("n", { "<Space>", "g", "a" }, { desc = "Add" }), mapping("n", { "x" }, { desc = "Cut" }) },
      { "/", "<Esc>", "<Esc>" }
    )

    reader.follow("n", nil)

    t.eq({ "", "all keys", "<Space>gax" }, trail[2])
  end)

  t.it("filters on / at the top, though / is one of the keys listed there", function()
    local reader, _, log = trail_of({ Reader.own("n", { "/" }) }, { "/", "x", "<Esc>", "<Esc>" })

    reader.follow("n", nil)

    t.eq({ { hide = true } }, Reader.actions(log))
  end)

  t.it("never offers a <Plug> or <SNR> mapping to the filter", function()
    local reader, trail = trail_of({
      mapping("n", { "<Plug>", "(x)" }),
      mapping("n", { "<SNR>", "1_y" }),
      mapping("n", { "z" }),
    }, { "/", "<Esc>", "<Esc>" })

    reader.follow("n", nil)

    t.eq("z", trail[2][3])
  end)
end)
