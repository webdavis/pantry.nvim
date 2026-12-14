local t = require("test.testutil")
local Helpers = require("tests.helpers")
local p = require("tests.helpers.parsers")
local n = Helpers.n
local eq = t.eq

t.describe("parsers teardown", function()
  Helpers.new_child()

  t.it("disable restores folds saved for a hidden buffer", function()
    p.setup({ folds = true })
    local buf = n.api.nvim_get_current_buf()
    n.api.nvim_set_option_value("foldmethod", "marker", { win = 0, scope = "local" })
    n.api.nvim_set_option_value("filetype", "c", { buf = buf })
    local other = n.api.nvim_create_buf(false, true)
    n.api.nvim_win_set_buf(0, other)

    n.exec_lua("require('pantry.parsers').disable()")
    n.api.nvim_win_set_buf(0, buf)

    eq("marker", n.api.nvim_get_option_value("foldmethod", { win = 0 }))
  end)

  t.it("disable restores folds that a split inherited", function()
    p.setup({ folds = true })
    n.command("setlocal foldmethod=marker foldexpr=1")
    n.api.nvim_set_option_value("filetype", "c", { buf = 0 })
    n.command("split")

    n.exec_lua("require('pantry.parsers').disable()")

    eq("marker", n.api.nvim_get_option_value("foldmethod", { win = 0 }))
    eq("1", n.api.nvim_get_option_value("foldexpr", { win = 0 }))
  end)

  t.it("disable restores folds that a tab split inherited", function()
    p.setup({ folds = true })
    n.command("setlocal foldmethod=marker foldexpr=1")
    n.api.nvim_set_option_value("filetype", "c", { buf = 0 })
    n.command("tab split")

    n.exec_lua("require('pantry.parsers').disable()")

    eq("marker", n.api.nvim_get_option_value("foldmethod", { win = 0 }))
    eq("1", n.api.nvim_get_option_value("foldexpr", { win = 0 }))
  end)

  t.it("disable preserves highlighting that a user started", function()
    p.setup()
    local buf = n.api.nvim_get_current_buf()
    n.api.nvim_buf_set_lines(buf, 0, -1, false, { "local value = 7" })
    n.exec_lua("vim.treesitter.start(0, 'lua')")
    n.api.nvim_set_option_value("filetype", "c", { buf = buf })

    n.exec_lua("require('pantry.parsers').disable()")
    local language = n.exec_lua([[
      local item = vim.inspect_pos(0, 0, 0).treesitter[1]
      return item and item.lang
    ]])

    eq("lua", language)
  end)

  t.it("disable preserves option values the user changed after attachment", function()
    p.setup({ folds = true })
    n.api.nvim_set_option_value("filetype", "c", { buf = 0 })
    n.command("setlocal indentexpr=7 foldmethod=indent foldexpr=1 syntax=cpp spelloptions=camel")

    n.exec_lua("require('pantry.parsers').disable()")

    eq("7", n.api.nvim_get_option_value("indentexpr", { buf = 0 }))
    eq("indent", n.api.nvim_get_option_value("foldmethod", { win = 0 }))
    eq("1", n.api.nvim_get_option_value("foldexpr", { win = 0 }))
    eq("cpp", n.api.nvim_get_option_value("syntax", { buf = 0 }))
    eq("camel", n.api.nvim_get_option_value("spelloptions", { buf = 0 }))
  end)

  t.it("setting up again removes highlighting from a newly skipped filetype", function()
    p.setup()
    local buf = p.open("c", "int main(void) {}")
    local before = p.highlighted(buf)

    p.setup({ skip = { "c" } })
    n.api.nvim_set_option_value("filetype", "c", { buf = buf })

    eq(true, before)
    eq(false, p.highlighted(buf))
  end)

  t.it("setting up again keeps tree-sitter on in an open buffer", function()
    p.setup()
    local buf = n.api.nvim_get_current_buf()
    n.api.nvim_buf_set_lines(buf, 0, -1, false, { "int main(void) {}" })
    n.api.nvim_set_option_value("filetype", "c", { buf = buf })

    p.setup()

    eq(true, p.highlighted(buf))
    eq("v:lua.require'nvim-treesitter'.indentexpr()", n.api.nvim_get_option_value("indentexpr", { buf = buf }))
  end)

  t.it("setup turns tree-sitter on in a buffer opened before it", function()
    local buf = p.open("c", "int main(void) {}")

    p.setup()

    eq(true, p.highlighted(buf))
  end)

  t.it("setting up again with folds off restores each window's own fold method", function()
    p.setup({ folds = true })
    n.command("edit " .. vim.fn.tempname() .. ".c")
    n.command("setlocal foldmethod=marker")
    n.command("vsplit")
    n.command("setlocal foldmethod=indent")
    n.command("doautocmd FileType c")
    local left, right = unpack(n.api.nvim_tabpage_list_wins(0))

    p.setup({ folds = false })

    eq({ "indent", "marker" }, {
      n.api.nvim_get_option_value("foldmethod", { win = left }),
      n.api.nvim_get_option_value("foldmethod", { win = right }),
    })
  end)

  t.it("setup with c skipped turns tree-sitter off in an open C buffer", function()
    p.setup()
    local buf = p.open("c", "int main(void) {}")

    p.setup({ skip = { "c" } })

    eq(false, p.highlighted(buf))
  end)

  t.it("disable restores folds in a tab that shows the buffer again", function()
    p.setup({ folds = true })
    n.command("edit " .. vim.fn.tempname() .. ".c")
    local buf = n.api.nvim_get_current_buf()
    n.command("tabnew")
    n.command("buffer " .. buf)

    n.exec_lua("require('pantry.parsers').disable()")

    eq("manual", n.api.nvim_get_option_value("foldmethod", { win = 0 }))
    eq("0", n.api.nvim_get_option_value("foldexpr", { win = 0 }))
  end)
end)
