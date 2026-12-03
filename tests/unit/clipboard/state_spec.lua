local t = require("test.testutil")
local copies = require("pantry.clipboard.state")
local eq = t.eq

t.describe("clipboard state", function()
  t.after_each(function()
    vim.fn.histdel(":")
    vim.fn.setreg("/", "")
  end)

  t.it("command copies the last command, or says there is none", function()
    local copy = copies.command
    vim.fn.histdel(":")

    eq({ nil, "no command yet" }, { copy.text({}) })
    vim.fn.histadd(":", "set number")
    eq("set number", copy.text({}))
  end)

  t.it("search copies the last search pattern, or says there is none", function()
    local copy = copies.search
    vim.fn.setreg("/", "")

    eq({ nil, "no search yet" }, { copy.text({}) })
    vim.fn.setreg("/", [[\<jar\>]])
    eq([[\<jar\>]], copy.text({}))
  end)

  t.it("cwd copies the working directory", function()
    eq(vim.fn.getcwd(), copies.cwd.text({}))
  end)
end)
