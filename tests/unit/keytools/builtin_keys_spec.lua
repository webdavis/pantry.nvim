local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools.builtin_keys")
end

local normal = "2. Normal mode\t\t\t\t\t\t*normal-index*"

t.describe("keytools builtin keys", function()
  t.it("reads a row of the normal-mode table as a mapping record", function()
    local builtin_keys = make_sut()

    local records = builtin_keys.read({ normal, "|CTRL-A|\tCTRL-A\t\t2  add N to number at/after cursor" })

    t.eq({ { mode = "n", keys = { "<C-a>" }, desc = "add N to number at/after cursor" } }, records)
  end)

  t.it("joins a row's continuation lines into its description", function()
    local builtin_keys = make_sut()

    local records = builtin_keys.read({
      normal,
      "|!|\t\t!{motion}{filter}\t ",
      "\t\t\t\t2  filter Nmove text through the {filter}",
      "\t\t\t\t   command",
    })

    t.eq("filter Nmove text through the {filter} command", records[1].desc)
  end)

  t.it("skips rows saying not used, with their continuation lines", function()
    local builtin_keys = make_sut()

    local records = builtin_keys.read({
      normal,
      "|CTRL-A|\tCTRL-A\t\t2  add N to number",
      " \t\tCTRL-Q\t\t   not used, or used for terminal",
      "\t\t\t\t   control flow",
    })

    t.eq({ { mode = "n", keys = { "<C-a>" }, desc = "add N to number" } }, records)
  end)

  t.it("reads no rows of the tables for other modes", function()
    local builtin_keys = make_sut()

    local records = builtin_keys.read({
      "1. Insert mode\t\t\t\t\t\t*insert-index*",
      "|i_CTRL-A|\tCTRL-A\t\tinsert previously inserted text",
      normal,
      "|CTRL-A|\tCTRL-A\t\t2  add N to number",
      "3. Visual mode\t\t\t\t\t\t*visual-index*",
      "|v_CTRL-A|\tCTRL-A\t\t2  add N to number in the highlighted text",
    })

    t.eq({ { mode = "n", keys = { "<C-a>" }, desc = "add N to number" } }, records)
  end)

  t.it("writes the index's key notation as a key sequence is written", function()
    local builtin_keys = make_sut()

    local records = builtin_keys.read({
      normal,
      "|CTRL-W_s|\tCTRL-W s\t   split current window in two parts",
      "|CTRL-<Tab>|\tCTRL-<Tab>\t   same as `g<Tab>`",
      "|<Tab>|\t\t<Tab>\t\t1  go to N newer entry in jump list",
    })

    t.eq(
      { { "<C-w>", "s" }, { "<C-Tab>" }, { "<Tab>" } },
      vim.tbl_map(function(record)
        return record.keys
      end, records)
    )
  end)
end)
