local t = require("test.testutil")

local make_sut = function(fields)
  return require("pantry.keytools.core.values").new(vim.tbl_extend("force", {
    lists = { ["<leader>b"] = "buffers", ["<C-w>l"] = "windows" },
    typed = function(key)
      return (key:gsub("<leader>", "<Space>"))
    end,
    buffers = function()
      return { { number = 3, name = "alpha.txt", modified = false }, { number = 5, name = "beta.txt", modified = true } }
    end,
    windows = function()
      return { { number = 1, name = "alpha.txt" }, { number = 2, name = "beta.txt" } }
    end,
  }, fields or {}))
end

t.describe("keytools live value lists", function()
  t.it("lists the open buffers under a prefix the lists option names, marking a modified one", function()
    local values = make_sut()

    local choices = values.choices("n", { "<Space>", "b" })

    t.eq({
      { key = "1", kind = "mapping", desc = "alpha.txt", feed = { "<Cmd>buffer 3<CR>" } },
      { key = "2", kind = "mapping", desc = "beta.txt [+]", feed = { "<Cmd>buffer 5<CR>" } },
    }, choices)
    t.eq("buffers", values.name("n", { "<Space>", "b" }))
  end)

  t.it("lists the windows to go to under a prefix the lists option names", function()
    local values = make_sut()

    local choices = values.choices("n", { "<C-w>", "l" })

    t.eq({ "<Cmd>1wincmd w<CR>", "<Cmd>2wincmd w<CR>" }, { choices[1].feed[1], choices[2].feed[1] })
  end)

  t.it("gives the tenth and later things the first free letter of their name", function()
    local many = {}
    for number = 1, 11 do
      many[number] = { number = number, name = number == 10 and "notes.md" or "nine.md" }
    end
    local values = make_sut({
      buffers = function()
        return many
      end,
    })

    local choices = values.choices("n", { "<Space>", "b" })

    t.eq({ "9", "n", "i" }, { choices[9].key, choices[10].key, choices[11].key })
  end)
end)
