local t = require("test.testutil")

local INDEX = {
  "2. Normal mode\t\t\t\t\t\t*normal-index*",
  "|CTRL-A|\tCTRL-A\t\t2  add N to number at/after cursor",
  "2.1 Text objects\t\t\t\t\t\t*objects*",
  "|v_iw|\t\tiw\t\t   inner word",
}

local make_sut = function(mappings)
  local index_reads = 0
  local records = require("pantry.keytools.core.keys.menu_records").reader({
    read = function(modes)
      return vim.tbl_filter(function(mapping)
        return mapping.mode == modes[1]
      end, mappings)
    end,
    roots = function()
      return { plugins = { "/plugins/harpoon" } }
    end,
    index_lines = function()
      index_reads = index_reads + 1
      return INDEX
    end,
    typed = function(key)
      return key:upper()
    end,
    prefix_desc = "keytools prefix",
  })
  return records, function()
    return index_reads
  end
end

t.describe("keytools menu records", function()
  t.it("names each mapping's owner and leaves out the prefix mappings", function()
    local records = make_sut({
      { mode = "i", keys = { "<Space>", "h" }, desc = "Harpoon", source = "/plugins/harpoon/lua/init.lua" },
      { mode = "i", keys = { "<Space>" }, desc = "keytools prefix" },
    })

    local found = records("i")

    t.eq(
      { { "Harpoon", "harpoon" } },
      vim.tbl_map(function(record)
        return { record.desc, record.owner }
      end, found)
    )
  end)

  t.it("adds Neovim's own keys of the mode, written as typed keys", function()
    local records = make_sut({})

    local found = records("n")

    t.eq({ { mode = "n", keys = { "<C-A>" }, desc = "add N to number at/after cursor", tag = "CTRL-A" } }, found)
  end)

  t.it("reads Neovim's key index once", function()
    local records, index_reads = make_sut({})

    records("n")
    records("x")

    t.eq(1, index_reads())
  end)
end)
