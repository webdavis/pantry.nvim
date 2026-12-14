local t = require("test.testutil")
local key_table = require("pantry.keytools.core.keys.key_table")

local builtins = {
  { mode = "n", keys = { "g", "g" }, desc = "cursor to line N, default first line" },
  { mode = "n", keys = { "<C-w>", "s" }, desc = "split current window in two parts" },
  { mode = "o", keys = { "i", "w" }, desc = '"inner word"' },
}

local make_sut = function()
  return require("pantry.keytools.core.keys.checks.builtin").new(builtins, "/nvim/runtime")
end

t.describe("keytools builtin check", function()
  t.it("finds a mapping that takes over one of Neovim's own keys in its mode, with its source", function()
    local builtin = make_sut()
    local keys = key_table.new({
      { mode = "n", keys = { "g", "g" }, source = "/p/a.lua" },
      { mode = "n", keys = { "i", "w" } },
      { mode = "n", keys = { "g", "x" } },
    })

    local findings = builtin.findings(keys, "n")

    t.eq({
      {
        check = "builtin",
        mode = "n",
        keys = "gg",
        source = "/p/a.lua",
        message = "gg takes over Neovim's own key: cursor to line N, default first line",
      },
    }, findings)
  end)

  t.it("matches key names whatever the case of their letters", function()
    local builtin = make_sut()
    local keys = key_table.new({ { mode = "n", keys = { "<C-W>", "s" } } })

    local findings = builtin.findings(keys, "n")

    t.eq(
      { "<C-W>s" },
      vim.tbl_map(function(finding)
        return finding.keys
      end, findings)
    )
  end)

  t.it("skips Neovim's own default mappings, set from its runtime", function()
    local builtin = make_sut()
    local keys =
      key_table.new({ { mode = "n", keys = { "g", "g" }, source = "/nvim/runtime/lua/vim/_core/defaults.lua" } })

    local findings = builtin.findings(keys, "n")

    t.eq({}, findings)
  end)

  t.it("skips a mapping with no source that Neovim describes as one of its defaults", function()
    local builtin = make_sut()
    local keys = key_table.new({ { mode = "n", keys = { "g", "g" }, desc = ":help gg-default" } })

    local findings = builtin.findings(keys, "n")

    t.eq({}, findings)
  end)
end)
