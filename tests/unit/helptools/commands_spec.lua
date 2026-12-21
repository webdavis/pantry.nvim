local t = require("test.testutil")

local commands = require("pantry.helptools.core.commands")

local names_of = function(found)
  return vim.tbl_map(function(row)
    return { row.name, row.nargs, row.line }
  end, found.rows)
end

t.describe("helptools commands", function()
  t.it("reads a command that Lua creates with its description, arguments and bang", function()
    local text =
      'local x = 1\nvim.api.nvim_create_user_command("Oil", function() end, { desc = "Open oil", nargs = "?", bang = true })\n'

    local found = commands({ { path = "plugin/oil.lua", text = text } })

    t.eq({
      rows = {
        {
          name = "Oil",
          desc = "Open oil",
          nargs = "?",
          bang = true,
          range = false,
          buffer = false,
          path = "plugin/oil.lua",
          line = 2,
          places = { { path = "plugin/oil.lua", line = 2 } },
        },
      },
      skipped = 0,
    }, found)
  end)

  t.it("reads a command created through a local name for vim.api", function()
    local text = "local api = vim.api\napi.nvim_create_user_command('Run', run, { nargs = 1 })\n"

    local found = commands({ { path = "lua/run.lua", text = text } })

    t.eq({ { "Run", "1", 2 } }, names_of(found))
  end)

  t.it("reads a command whose name is a local string constant", function()
    local text = 'local NAME = "Grep"\nvim.api.nvim_create_user_command(NAME, grep, {})\n'

    local found = commands({ { path = "lua/grep.lua", text = text } })

    t.eq({ { "Grep", "0", 2 } }, names_of(found))
  end)

  t.it("reads a Vim script command with the comment above it as its description", function()
    local text = '" Open the git status window\ncommand! -nargs=1 -bang -range Gstatus call s:Status(<q-args>)\n'

    local found = commands({ { path = "plugin/fugitive.vim", text = text } })

    t.eq({
      {
        name = "Gstatus",
        desc = "Open the git status window",
        nargs = "1",
        bang = true,
        range = ".",
        buffer = false,
        path = "plugin/fugitive.vim",
        line = 2,
        places = { { path = "plugin/fugitive.vim", line = 2 } },
      },
    }, found.rows)
  end)

  t.it("marks a command made for one buffer", function()
    local found = commands({
      { path = "ftplugin/go.lua", text = 'vim.api.nvim_buf_create_user_command(0, "Fmt", fmt, {})\n' },
      { path = "ftplugin/go.vim", text = "command! -buffer Lint call Lint()\n" },
    })

    t.eq(
      { { "Fmt", true }, { "Lint", true } },
      vim.tbl_map(function(row)
        return { row.name, row.buffer }
      end, found.rows)
    )
  end)

  t.it("keeps a command defined in two files once, with both places", function()
    local found = commands({
      { path = "plugin/oil.lua", text = 'vim.api.nvim_create_user_command("Oil", open, {})\n' },
      { path = "lua/oil/init.lua", text = '\nvim.api.nvim_create_user_command("Oil", open, {})\n' },
    })

    t.eq(
      { { "Oil", { { path = "plugin/oil.lua", line = 1 }, { path = "lua/oil/init.lua", line = 2 } } } },
      vim.tbl_map(function(row)
        return { row.name, row.places }
      end, found.rows)
    )
  end)

  t.it("skips and counts a command whose name is built while the plugin runs", function()
    local found = commands({
      { path = "lua/a.lua", text = 'vim.api.nvim_create_user_command(prefix .. "Run", run, {})\n' },
      { path = "lua/b.lua", text = "vim.api.nvim_create_user_command(name, run, {})\n" },
      { path = "plugin/c.vim", text = "exe 'command! -nargs=1 ' . s:name . ' call s:Run()'\n" },
    })

    t.eq({ rows = {}, skipped = 3 }, found)
  end)

  t.it("ignores a call inside a Lua comment", function()
    local text = '-- vim.api.nvim_create_user_command("Old", f, {})\nvim.api.nvim_create_user_command("New", f, {})\n'

    local found = commands({ { path = "lua/a.lua", text = text } })

    t.eq({ { "New", "0", 2 } }, names_of(found))
  end)

  t.it("writes a command's range as Neovim reports it", function()
    local text = table.concat({
      'vim.api.nvim_create_user_command("A", f, { range = true })',
      'vim.api.nvim_create_user_command("B", f, { range = "%" })',
      'vim.api.nvim_create_user_command("C", f, { range = 2 })',
      'vim.api.nvim_create_user_command("D", f, { range = false })',
    }, "\n")

    local found = commands({ { path = "lua/a.lua", text = text } })

    t.eq(
      { ".", "%", "2", false },
      vim.tbl_map(function(row)
        return row.range
      end, found.rows)
    )
  end)
end)
