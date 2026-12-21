local t = require("test.testutil")
local list_diff = require("pantry.packtools.core.list_diff")

local oil = { src = "https://github.com/stevearc/oil.nvim", when = "startup" }

t.describe("packtools list diff", function()
  t.it("names a plugin only in the saved list as added", function()
    t.eq({ { plugin = "oil.nvim", change = "added" } }, list_diff.diff({}, { oil }))
  end)

  t.it("names a plugin only in the running list as removed", function()
    t.eq({ { plugin = "oil.nvim", change = "removed" } }, list_diff.diff({ oil }, {}))
  end)

  t.it("names a changed source with its old and new address", function()
    local fork = vim.tbl_extend("force", oil, { src = "https://github.com/fork/oil.nvim" })

    t.eq({ { plugin = "oil.nvim", field = "src", from = oil.src, to = fork.src } }, list_diff.diff({ oil }, { fork }))
  end)

  t.it("names a changed version, including one newly set", function()
    local pinned = vim.tbl_extend("force", oil, { version = "v2" })

    t.eq({ { plugin = "oil.nvim", field = "version", to = "v2" } }, list_diff.diff({ oil }, { pinned }))
  end)

  t.it("names each changed trigger field", function()
    local on_keys = vim.tbl_extend("force", oil, { when = "keys", keys = { "-" } })

    t.eq({
      { plugin = "oil.nvim", field = "keys", to = { "-" } },
      { plugin = "oil.nvim", field = "when", from = "startup", to = "keys" },
    }, list_diff.diff({ oil }, { on_keys }))
  end)

  t.it("never compares functions, which the saved list cannot carry", function()
    local with_setup = vim.tbl_extend("force", oil, { setup = function() end })

    t.eq({}, list_diff.diff({ with_setup }, { oil }))
  end)

  t.it("names a plugin from a local folder after the folder", function()
    t.eq(
      { { plugin = "pns", change = "added" } },
      list_diff.diff({}, { { dir = "/data/paired/pns/", when = "startup" } })
    )
  end)

  t.it("writes every change in one notice that ends by asking for a restart", function()
    t.eq(
      'plugins.lua changed: oil.nvim added; flash removed; mini version v1 → none; hop keys none → { "s" }; '
        .. "restart Neovim to apply",
      list_diff.notice({
        { plugin = "oil.nvim", change = "added" },
        { plugin = "flash", change = "removed" },
        { plugin = "mini", field = "version", from = "v1" },
        { plugin = "hop", field = "keys", to = { "s" } },
      }, "/home/me/lua/plugins.lua")
    )
  end)

  t.it("gives no notice when the saved list matches the running one", function()
    t.eq(nil, list_diff.notice({}, "plugins.lua"))
  end)

  t.it("steps over the gaps a list leaves where an entry was nil", function()
    local list = { oil, nil, { src = "https://github.com/folke/flash.nvim" } }

    t.eq({ oil, { src = "https://github.com/folke/flash.nvim" } }, list_diff.readable(list))
  end)

  t.it("drops functions and writes a version range as text, so the list crosses as JSON", function()
    local range = vim.version.range("1.x")
    local list = { { src = oil.src, version = range, setup = function() end } }

    t.eq({ { src = oil.src, version = tostring(range) } }, list_diff.readable(list))
  end)

  t.it("says the saved list could not be read, and why", function()
    t.eq("could not read plugins.lua: boom", list_diff.unreadable("/home/me/lua/plugins.lua", "boom"))
  end)

  t.it("writes a function inside a field as a marker, so the rest of the field still compares", function()
    local list = { { src = oil.src, keys = { { "-", function() end, desc = "parent" } } } }

    t.eq({ { src = oil.src, keys = { { "-", "<function>", desc = "parent" } } } }, list_diff.readable(list))
  end)

  t.it("names a changed key lhs after both lists cross as JSON, which keeps a mixed table's number keys", function()
    local key = function(lhs)
      return { { src = oil.src, keys = { { lhs, "<cmd>Oil<cr>", desc = "parent" } } } }
    end
    local crossed = function(lhs)
      return vim.json.decode(vim.json.encode(list_diff.readable(key(lhs))))
    end

    t.eq({
      {
        plugin = "oil.nvim",
        field = "keys",
        from = { { ["1"] = "<leader>x", ["2"] = "<cmd>Oil<cr>", desc = "parent" } },
        to = { { ["1"] = "<leader>y", ["2"] = "<cmd>Oil<cr>", desc = "parent" } },
      },
    }, list_diff.diff(crossed("<leader>x"), crossed("<leader>y")))
  end)
end)
