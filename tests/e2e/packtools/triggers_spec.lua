local t = require("test.testutil")
local Helpers = require("tests.helpers")
local repos = require("tests.helpers.packtools_repos")
local n = Helpers.n

local setup = function(plugins)
  n.exec_lua([[require("pantry.packtools").setup({ plugins = ... })]], plugins)
end

local never = { event = "User", pattern = "PacktoolsNever" }

t.describe("packtools loading on demand through the real vim.pack", function()
  local home

  t.before_each(function()
    home = repos.home()
    repos.start(home)
  end)

  t.after_each(function()
    vim.fn.delete(home, "rf")
  end)

  t.it("loads a waiting plugin when asked by name", function()
    local repo = repos.repository(home, "asked", { ["plugin/asked.lua"] = { "vim.g.asked = true" } })
    setup({ { src = repo, when = never } })

    n.exec_lua([[require("pantry.packtools").load("asked")]])

    t.eq(
      { true, "asked" },
      n.exec_lua([[
      return { vim.g.asked, require("pantry.packtools").actions().times()[1].why }
    ]])
    )
  end)

  t.it("loads a plugin on its command and runs the command with its range, bang, arguments and modifiers", function()
    local repo = repos.repository(home, "commanded", {
      ["plugin/commanded.lua"] = {
        "vim.api.nvim_create_user_command('Pt', function(args)",
        "  vim.g.ran = { args.line1, args.line2, args.bang, args.args, args.smods.silent }",
        "end, { range = true, bang = true, nargs = '*' })",
      },
    })
    setup({ { src = repo, when = never, cmds = { "Pt" } } })
    n.exec_lua("vim.api.nvim_buf_set_lines(0, 0, -1, false, { 'a', 'b', 'c' })")

    n.command("silent 2,3Pt! one two")

    t.eq({ 2, 3, true, "one two", true }, n.exec_lua("return vim.g.ran"))
  end)

  t.it("loads a plugin on its command while another command starts with the same name", function()
    local repo = repos.repository(home, "barred", {
      ["plugin/barred.lua"] = {
        "vim.api.nvim_create_user_command('Pt', function(args) vim.g.ran = args.args end, { nargs = '*' })",
      },
    })
    n.command("command! Ptsigns let g:wrong = 1")
    setup({ { src = repo, when = never, cmds = { "Pt" } } })

    n.command("Pt status | echo 1")

    t.eq({ "status | echo 1", false }, n.exec_lua("return { vim.g.ran, vim.g.wrong ~= nil }"))
  end)

  t.it("completes a command's arguments before its plugin is loaded", function()
    local repo = repos.repository(home, "completed", {
      ["plugin/completed.lua"] = {
        "vim.api.nvim_create_user_command('Pt', function() end, { nargs = 1, complete = function(lead)",
        "  return vim.tbl_filter(function(word) return vim.startswith(word, lead) end, { 'alpha', 'beta' })",
        "end })",
      },
    })
    setup({ { src = repo, when = never, cmds = { "Pt" } } })

    n.feed(":Pt a<Tab>")

    t.eq("Pt alpha", n.exec_lua("return vim.fn.getcmdline()"))
  end)

  t.it("loads a plugin on its command and runs the command with the count typed before it", function()
    local repo = repos.repository(home, "counted", {
      ["plugin/counted.lua"] = {
        "vim.api.nvim_create_user_command('Pt', function(args) vim.g.count = args.count end, { count = true })",
      },
    })
    setup({ { src = repo, when = never, cmds = { "Pt" } } })
    n.exec_lua("vim.api.nvim_buf_set_lines(0, 0, -1, false, { 'a', 'b', 'c', 'd', 'e', 'f', 'g', 'h' })")

    n.command("7Pt")

    t.eq(7, n.exec_lua("return vim.g.count"))
  end)

  t.it("leaves a used plugin unloaded after the late batch until it is used", function()
    local repo = repos.repository(home, "used", { ["plugin/used.lua"] = { "vim.g.used = true" } })
    setup({
      { src = repo, when = "used" },
      repos.repository(home, "late", { ["plugin/late.lua"] = { "vim.g.late = true" } }),
    })
    local before = n.exec_lua("return { vim.g.late, vim.g.used }")

    n.exec_lua([[require("pantry.packtools").load("used")]])

    t.eq({ { true }, true }, { before, n.exec_lua("return vim.g.used") })
  end)

  t.it("runs a woken plugin's module once and keeps what its setup did", function()
    local woken = repos.repository(home, "woken", {
      ["lua/woken.lua"] = { "vim.g.woken_runs = (vim.g.woken_runs or 0) + 1", "return {}" },
    })
    local waker = repos.repository(home, "waker", { ["plugin/waker.lua"] = { "" } })

    n.exec_lua(
      [[
      local woken, waker = ...
      require("pantry.packtools").setup({ plugins = {
        { src = woken, when = "used", setup = function() require("woken").ready = true end },
        { src = waker, setup = function() vim.g.ready = require("woken").ready end },
      } })
    ]],
      woken,
      waker
    )

    t.eq({ 1, true }, n.exec_lua("return { vim.g.woken_runs, vim.g.ready }"))
  end)

  t.it("wakes a plugin whose module sits in a folder with no init file", function()
    local nested = repos.repository(home, "nested", { ["lua/x/y.lua"] = { "return { name = 'y' }" } })
    n.exec_lua([[require("pantry.packtools").setup({ plugins = { { src = ..., when = "used" } } })]], nested)

    t.eq("y", n.exec_lua("return require('x.y').name"))
  end)
end)
