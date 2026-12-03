local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local j = Helpers.jumping()
local eq = t.eq

local tasks = { "- [ ] one", "text", "- [x] two" }

t.describe("markdown setup", function()
  Helpers.new_child()

  t.it("pantry.setup turns markdown on", function()
    n.exec_lua([[require("pantry").setup({ markdown = {} })]])
    j.open("markdown", tasks)
    j.at(1)
    eq(3, j.press("]x"))
  end)

  t.it("a key set to false keeps Neovim's meaning", function()
    n.exec_lua([[require("pantry.markdown").setup({ keys = { ["]x"] = false } })]])
    j.open("markdown", tasks)
    j.at(1)
    eq(1, j.press("]x"))
  end)

  t.it("a key set to false leaves its partner on", function()
    n.exec_lua([[require("pantry.markdown").setup({ keys = { ["]x"] = false } })]])
    j.open("markdown", tasks)
    j.at(3)
    eq(1, j.press("[x"))
  end)

  t.it("the keys are buffer-local", function()
    n.exec_lua([[require("pantry.markdown").setup()]])
    j.open("markdown", tasks)
    eq(1, n.exec_lua("return " .. [[vim.fn.maparg("]x", "n", false, true).buffer]]))
    n.command("enew")
    eq("", n.fn.maparg("]x", "n"))
  end)

  t.it("a markdown buffer open before setup gets the keys", function()
    j.open("markdown", tasks)
    n.exec_lua([[require("pantry.markdown").setup()]])
    j.at(1)
    eq(3, j.press("]x"))
  end)

  t.it("checkhealth pantry lists markdown", function()
    n.exec_lua([[require("pantry").setup({ markdown = {} })]])
    n.command("checkhealth pantry")
    local report = table.concat(n.api.nvim_buf_get_lines(0, 0, -1, false), "\n")
    eq(true, report:find("markdown is on", 1, true) ~= nil)
  end)

  t.it("a later setup removes a key it turns off in open buffers, and disable() removes the rest", function()
    n.exec_lua([[require("pantry.markdown").setup()]])
    j.open("markdown", tasks)
    n.exec_lua([[require("pantry.markdown").setup({ keys = { ["]x"] = false } })]])
    eq({ "", true }, { n.fn.maparg("]x", "n"), n.fn.maparg("[x", "n") ~= "" })
    eq(true, n.exec_lua([[return require("pantry.markdown").is_enabled()]]))
    n.exec_lua([[require("pantry.markdown").disable()]])
    eq("", n.fn.maparg("[x", "n"))
    n.api.nvim_set_option_value("filetype", "markdown", { buf = 0 })
    eq("", n.fn.maparg("[x", "n"))
    eq(false, n.exec_lua([[return require("pantry.markdown").is_enabled()]]))
  end)

  t.it("setup() names a keys option of the wrong type", function()
    t.matches(
      "pantry%.markdown%.keys: expected table, got string",
      t.pcall_err(n.exec_lua, [[require("pantry.markdown").setup({ keys = "]x" })]])
    )
  end)

  t.it("setup() rejects an empty key without replacing existing mappings", function()
    n.exec_lua([[require("pantry.markdown").setup()]])
    j.open("markdown", tasks)
    j.at(1)

    local message =
      t.pcall_err(n.exec_lua, [[require("pantry.markdown").setup({ keys = { [""] = false, ["]x"] = false } })]])

    t.matches('pantry%.markdown%.keys%[""%]: expected', message)
    eq(3, j.press("]x"))
  end)

  t.it("replacing and disabling markdown preserves user autocmds in its group", function()
    n.exec_lua([[
      require("pantry.markdown").setup()
      local group = vim.api.nvim_create_augroup("pantry.markdown", { clear = false })
      vim.api.nvim_create_autocmd("FileType", {
        group = group,
        pattern = "markdown",
        callback = function(event)
          vim.b[event.buf].user_markdown_event = true
        end,
      })
    ]])

    n.exec_lua([[
      local markdown = require("pantry.markdown")
      markdown.setup()
      markdown.disable()
    ]])
    j.open("markdown", tasks)

    eq(true, n.exec_lua([[return vim.b.user_markdown_event]]))
  end)
end)
