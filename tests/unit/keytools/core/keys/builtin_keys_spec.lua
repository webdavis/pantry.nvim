local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools.core.keys.builtin_keys")
end

local normal = "2. Normal mode\t\t\t\t\t\t*normal-index*"

t.describe("keytools builtin keys", function()
  t.it("reads a row of the normal-mode table as a mapping record", function()
    local builtin_keys = make_sut()

    local records = builtin_keys.read({ normal, "|CTRL-A|\tCTRL-A\t\t2  add N to number at/after cursor" })

    t.eq({ { mode = "n", keys = { "<C-a>" }, desc = "add N to number at/after cursor", tag = "CTRL-A" } }, records)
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

    t.eq({ { mode = "n", keys = { "<C-a>" }, desc = "add N to number", tag = "CTRL-A" } }, records)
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

    t.eq({ { mode = "n", keys = { "<C-a>" }, desc = "add N to number", tag = "CTRL-A" } }, records)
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

  t.it("reads the window, square bracket, g and z tables as normal mode", function()
    local builtin_keys = make_sut()

    local records = builtin_keys.read({
      "2.2 Window commands\t\t\t\t\t\t*CTRL-W*",
      "|CTRL-W_+|\tCTRL-W +\t   increase current window height N lines",
      "2.3 Square bracket commands\t\t\t\t\t*[* *]*",
      "|[#|\t\t[#\t\t1  cursor to N previous unmatched #if",
      "2.4 Commands starting with 'g'\t\t\t\t\t\t*g*",
      '|g#|\t\tg#\t\t1  like "#"',
      "2.5 Commands starting with 'z'\t\t\t\t\t\t*z*",
      "|z+|\t\tz+\t\t   cursor on line N",
    })

    t.eq({
      { mode = "n", keys = { "<C-w>", "+" }, desc = "increase current window height N lines", tag = "CTRL-W_+" },
      { mode = "n", keys = { "[", "#" }, desc = "cursor to N previous unmatched #if", tag = "[#" },
      { mode = "n", keys = { "g", "#" }, desc = 'like "#"', tag = "g#" },
      { mode = "n", keys = { "z", "+" }, desc = "cursor on line N", tag = "z+" },
    }, records)
  end)

  t.it("reads a text object for operator-pending and visual mode", function()
    local builtin_keys = make_sut()

    local records = builtin_keys.read({
      "2.1 Text objects\t\t\t\t\t\t*objects*",
      '|v_iw|\t\tiw\t\t   "inner word"',
    })

    t.eq({
      { mode = "o", keys = { "i", "w" }, desc = '"inner word"', tag = "v_iw" },
      { mode = "x", keys = { "i", "w" }, desc = '"inner word"', tag = "v_iw" },
    }, records)
  end)

  t.it("keeps the keys before an argument and names the argument", function()
    local builtin_keys = make_sut()

    local records = builtin_keys.read({
      normal,
      "|f|\t\tf{char}\t\t1  cursor to Nth occurrence of {char} to the right",
      '|quote|\t\t"{register}\t   use {register} for next delete, yank or put',
      "|CTRL-W|\tCTRL-W {char}\t   window commands, see |CTRL-W|",
    })

    t.eq(
      {
        { keys = { "f" }, arg = "char" },
        { keys = { '"' }, arg = "register" },
        { keys = { "<C-w>" }, arg = "char" },
      },
      vim.tbl_map(function(record)
        return { keys = record.keys, arg = record.arg }
      end, records)
    )
  end)

  t.it("leaves out the register that the index writes before a key", function()
    local builtin_keys = make_sut()

    local records = builtin_keys.read({ normal, '|y|\t\t["x]y{motion}\t   yank Nmove text [into register x]' })

    t.eq({ { "y" }, "motion" }, { records[1].keys, records[1].arg })
  end)
end)
