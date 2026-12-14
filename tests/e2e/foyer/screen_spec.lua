local t = require("test.testutil")
local Highlights = require("pantry.foyer.highlights")
local tools = require("tests.helpers.foyer").make_tools
local eq = t.eq

t.describe("foyer screen", function()
  local window
  local resize = function(width, height)
    vim.api.nvim_win_set_config(window, { width = width, height = height })
  end

  t.before_each(function()
    window = vim.api.nvim_open_win(0, true, { relative = "editor", row = 0, col = 0, width = 40, height = 22 })
  end)
  t.after_each(function()
    if vim.api.nvim_win_is_valid(window) then
      vim.api.nvim_win_close(window, true)
    end
    vim.cmd("silent! tabonly")
    vim.cmd("silent! %bwipeout!")
    vim.cmd("set number& relativenumber& signcolumn& foldcolumn& list& cursorline&")
    vim.cmd("set cursorcolumn& colorcolumn& spell& wrap& statuscolumn& winbar& fillchars&")
  end)

  local show = function(overrides, fake)
    local config = {
      limit = 9,
      width = 40,
      hint = false,
      untracked = true,
      tasks = { source = "TASKS.md", limit = 3, title = "Tasks" },
      pins = {},
      actions = {},
    }
    fake = fake or tools()
    require("pantry.foyer.screen").show(vim.tbl_extend("force", config, overrides or {}), fake)
    return fake
  end

  local lines = function()
    local drawn = vim.api.nvim_buf_get_lines(0, 0, -1, false)
    while drawn[1] == "" do
      table.remove(drawn, 1)
    end
    return drawn
  end

  local press = function(keys)
    vim.api.nvim_feedkeys(vim.keycode(keys), "x", false)
  end

  -- Keys fed in a test run no main loop, so the CursorMoved that typing fires is fired by hand.
  local move = function(keys)
    press(keys)
    vim.api.nvim_exec_autocmds("CursorMoved", { buffer = 0 })
  end

  local with_tasks = function()
    return tools({
      read = function(path)
        return path == "/work/pantry/TASKS.md" and { "# Tasks", "", "- [ ] Write the docs" } or nil
      end,
    })
  end

  t.it("the screen is drawn at once in a scratch buffer, before git answers", function()
    show()
    eq({ "  pantry   /work/pantry" }, lines())
    eq("nofile", vim.bo.buftype)
  end)

  t.it("the branch and the changed files appear when git answers", function()
    local fake = show()
    fake.answer("## main\0 M lua/one.lua\0")
    eq({
      "  pantry   /work/pantry",
      "   main ",
      "",
      "╭─ Work in progress ────────── 1 file ─╮",
      "│  1  ● modified  lua/one.lua          │",
      "╰" .. string.rep("─", 38) .. "╯",
    }, lines())
  end)

  t.it("the lines of each change and the last commit appear when git answers", function()
    resize(40, 8)
    local fake = show(
      {},
      tools({
        now = function()
          return 1600
        end,
      })
    )
    fake.answer("## main\0MM lua/one.lua\0")
    fake.asked.diff("4\t1\tlua/one.lua\0")
    fake.asked["diff --cached"]("1\t0\tlua/one.lua\0")
    fake.asked.log("1000\0Fix the exit\n")
    eq("   main    last commit 10 min ago · Fix…", lines()[2])
    eq("╭─ Work in progress ── 1 file · +5 −1 ─╮", lines()[4])
    eq("│  1  ● modified  …ne.lua +5 −1  ▰▱▱▱▱ │", lines()[5])
  end)

  t.it("the screen is the buffer foyer, of filetype pantry-foyer, set once it is drawn", function()
    local seen
    local autocmd = vim.api.nvim_create_autocmd("FileType", {
      pattern = "pantry-foyer",
      callback = function()
        seen = vim.api.nvim_buf_get_lines(0, 0, -1, false)
      end,
    })
    t.finally(function()
      vim.api.nvim_del_autocmd(autocmd)
    end)

    show()

    eq({ "pantry://foyer", "pantry-foyer" }, { vim.fn.bufname(), vim.bo.filetype })
    eq(vim.api.nvim_buf_get_lines(0, 0, -1, false), seen)
  end)

  t.it("a file named foyer in the working folder does not stop the screen", function()
    vim.cmd.badd("foyer")

    show(PIN)

    eq("pantry://foyer", vim.fn.bufname())
  end)

  t.it("showing the screen while another tab shows it moves it to this window", function()
    show()
    vim.cmd.tabnew()

    show()

    eq(1, #vim.tbl_filter(function(buf)
      return vim.bo[buf].filetype == "pantry-foyer"
    end, vim.api.nvim_list_bufs()))
    eq("pantry://foyer", vim.fn.bufname())
  end)

  t.it("an answer from git after the screen is gone is dropped", function()
    local fake = show()
    vim.cmd("bwipeout!")
    fake.answer("## main\0")
  end)

  t.it("a row key opens the file of its row", function()
    local fake = show()
    fake.answer("## main\0 M one.lua\0 M two.lua\0")
    press("2")
    press("1")
    eq({ { "/work/pantry/two.lua" }, { "/work/pantry/one.lua" } }, fake.opened)
  end)

  t.it("a digit whose row is gone after a redraw opens nothing", function()
    local fake = show()
    fake.answer("## main\0 M one.lua\0 M two.lua\0")
    fake.answer("## main\0 M one.lua\0")
    press("2")
    eq({}, fake.opened)
  end)

  t.it("every digit is mapped from the first paint, and a digit with no row does nothing", function()
    local fake = show()

    local mapped = vim.tbl_map(function(digit)
      return vim.fn.maparg(digit, "n", false, true).buffer
    end, { "1", "2", "3", "4", "5", "6", "7", "8", "9", "0" })
    press("5")

    eq({ 1, 1, 1, 1, 1, 1, 1, 1, 1, 1 }, mapped)
    eq({}, fake.opened)
  end)

  t.it("Enter opens the initially selected row", function()
    local fake = show()
    fake.answer("## main\0 M one.lua\0 M two.lua\0")

    press("<CR>")

    eq({ { "/work/pantry/one.lua" } }, fake.opened)
  end)

  t.it("Enter opens the row selected after moving the cursor", function()
    local fake = show()
    fake.answer("## main\0 M one.lua\0 M two.lua\0")
    move("j")

    press("<CR>")

    eq({ { "/work/pantry/two.lua" } }, fake.opened)
  end)

  t.it("the cursor moves only between rows", function()
    resize(40, 28)
    local fake = show({}, with_tasks())
    fake.answer("## main\0 M one.lua\0 M two.lua\0")
    local row_of = function()
      local line = vim.api.nvim_get_current_line()
      return { line:match("│  (%d)  "), vim.api.nvim_win_get_cursor(0)[2] }
    end

    local visited = { row_of() }
    for _, key in ipairs({ "j", "j", "k", "G", "gg", "$" }) do
      move(key)
      table.insert(visited, row_of())
    end

    eq({ { "1", 5 }, { "2", 5 }, { "3", 5 }, { "2", 5 }, { "3", 5 }, { "1", 5 }, { "1", 5 } }, visited)
  end)

  local current_marks = function()
    local marks = {}
    for _, mark in ipairs(vim.api.nvim_buf_get_extmarks(0, -1, 0, -1, { details = true })) do
      local details = mark[4]
      local group = details.hl_group or (details.virt_text and details.virt_text[1][2])
      if vim.tbl_contains({ "PantryFoyerCursorRow", "PantryFoyerCursorBar", "PantryFoyerKeyCurrent" }, group) then
        table.insert(marks, { mark[2], mark[3], details.end_col, details.hl_group, details.virt_text })
      end
    end
    return marks
  end

  t.it("the row under the cursor gets the current keycap, the bar and the cursor-row highlight", function()
    local fake = show()
    fake.answer("## main\0 M one.lua\0 M two.lua\0")
    local line = vim.api.nvim_win_get_cursor(0)[1] - 1
    local inside = #vim.api.nvim_get_current_line() - #"│"
    eq({
      { line, 3, inside, "PantryFoyerCursorRow" },
      { line, 3, nil, nil, { { "▌", "PantryFoyerCursorBar" } } },
      { line, 4, 7, "PantryFoyerKeyCurrent" },
    }, current_marks())
    move("j")
    eq(line + 1, current_marks()[1][1])
    eq(3, #current_marks())
  end)

  t.it("the open tasks of the task file are drawn", function()
    show({}, with_tasks())
    eq("│  1  ☐ Write the docs" .. string.rep(" ", 17) .. "│", lines()[4])
  end)

  t.it("choosing a task opens the task file at its line", function()
    local fake = show({}, with_tasks())
    press("<CR>")
    eq({ { "/work/pantry/TASKS.md", 3 } }, fake.opened)
  end)

  local with_command = function(result)
    local fake = tools()
    fake.run = function(_, _, done)
      fake.finish = function()
        done(result)
      end
    end
    return fake
  end

  t.it("closing the screen stops a task command that has not answered", function()
    local stopped = false
    local fake = tools({
      run = function()
        return function()
          stopped = true
        end
      end,
    })
    show({ tasks = { source = { "chores" }, title = "Tasks", limit = 3 } }, fake)

    press("q")

    eq(true, stopped)
  end)

  t.it("a successful task reply delivered after disable does not call the mapper", function()
    local fake = with_command({ code = 0, stdout = "[]", stderr = "" })
    local jar = require("pantry.foyer.jar").new(require("pantry.foyer.screen"), fake, Highlights.new())
    t.finally(jar.disable)
    local mapped = 0
    jar.setup({
      autoopen = false,
      ignored = true,
      tasks = {
        source = { "chores" },
        map = function(items)
          mapped = mapped + 1
          return items
        end,
      },
    })
    jar.open()

    jar.disable()
    fake.finish()

    eq(0, mapped)
  end)

  t.it("the next reply cleans up a screen wiped with noautocmd", function()
    local fake = with_command({ code = 0, stdout = "[]", stderr = "" })
    local resized = #vim.api.nvim_get_autocmds({ event = "WinResized" })
    local mapped = false
    show({
      tasks = {
        limit = 3,
        title = "Tasks",
        source = { "chores" },
        map = function(items)
          mapped = true
          return items
        end,
      },
    }, fake)
    vim.cmd("noautocmd bwipeout!")

    fake.finish()
    fake.answer("## main\0")

    eq(false, mapped)
    eq(resized, #vim.api.nvim_get_autocmds({ event = "WinResized" }))
  end)

  t.it("the tasks of a source command appear when it finishes, and open through the open option", function()
    local fake = with_command({ code = 0, stdout = '[{"text": "Fix the exit", "id": 7}]', stderr = "" })
    local opened = {}
    show({
      tasks = {
        limit = 3,
        title = "Tasks",
        source = { "chores", "list" },
        open = function(item, root)
          table.insert(opened, { item.id, root })
        end,
      },
    }, fake)
    eq({ "  pantry   /work/pantry" }, lines())
    fake.finish()
    eq("╭─ Tasks ─────── from chores · 1 open ─╮", lines()[3])
    press("<CR>")
    eq({ { 7, "/work/pantry" } }, opened)
  end)

  t.it("a failing source command shows what failed on one dim line, and the screen still draws", function()
    local fake = with_command({ code = 2, stdout = "", stderr = "no such project\n" })
    show({ tasks = { limit = 3, title = "Tasks", source = { "chores", "list" } } }, fake)
    fake.finish()
    fake.answer("## main\0")
    eq({
      "  pantry   /work/pantry",
      "   main ",
      "",
      "╭─ Tasks ──────────────── from chores ─╮",
      "│     chores failed with exit code 2:… │",
      "╰" .. string.rep("─", 38) .. "╯",
    }, lines())
  end)

  t.it(
    "with ignored = false, recent files appear once git says which it ignores, and a failed answer keeps them all",
    function()
      local fake = tools({
        recent = function()
          return { "/work/pantry/build.log", "/work/pantry/one.lua", "/elsewhere/two.lua" }
        end,
      })
      fake.ignored = function(root, paths, done)
        fake.asked_ignored = { root, paths }
        fake.say_ignored = done
      end
      show({ ignored = false }, fake)
      eq({ "/work/pantry", { "/work/pantry/build.log", "/work/pantry/one.lua" } }, fake.asked_ignored)
      eq({ "  pantry   /work/pantry" }, lines())
      fake.say_ignored({ ["/work/pantry/build.log"] = true })
      eq("│  1  one.lua" .. string.rep(" ", 25) .. " │", lines()[4])
      eq(5, #lines())
      fake.say_ignored(nil)
      eq(6, #lines())
    end
  )

  t.it("a recent file removed before Git answers does not keep its digit", function()
    local gone = "/work/pantry/gone.lua"
    local kept = "/work/pantry/kept.lua"
    local deleted = false
    local reply
    local fake = tools({
      recent = function()
        return { gone, kept }
      end,
      exists = function(path)
        return path ~= gone or not deleted
      end,
      ignored = function(_, _, done)
        reply = done
      end,
    })
    show({ tasks = false, ignored = false }, fake)

    deleted = true
    reply({})
    press("1")

    eq({ { kept } }, fake.opened)
  end)

  t.it("tasks = false reads no task file", function()
    show({ tasks = false }, with_tasks())
    eq({ "  pantry   /work/pantry" }, lines())
  end)

  t.it("a pin letter opens its file", function()
    local fake = show({ pins = { r = "README.md" } })
    press("r")
    eq({ { "/work/pantry/README.md" } }, fake.opened)
  end)

  t.it("a pin whose file disappears no longer intercepts its letter", function()
    local exists = true
    local fake = tools({
      exists = function()
        return exists
      end,
    })
    show({ pins = { j = "justfile" } }, fake)

    exists = false
    fake.answer("## main\0")
    press("j")

    eq({}, fake.opened)
  end)

  t.it("an action letter runs its function", function()
    local ran = 0
    show({ actions = { f = {
      desc = "find",
      action = function()
        ran = ran + 1
      end,
    } } })
    press("f")
    eq(1, ran)
  end)

  t.it("q closes the screen and goes back to the buffer before it", function()
    local before = vim.api.nvim_get_current_buf()
    show()
    local screen = vim.api.nvim_get_current_buf()
    press("q")
    eq(before, vim.api.nvim_get_current_buf())
    eq(false, vim.api.nvim_buf_is_valid(screen))
  end)

  t.it("closing the screen removes its resize autocommand", function()
    local before = #vim.api.nvim_get_autocmds({ event = "WinResized" })
    show()

    press("q")

    eq(before, #vim.api.nvim_get_autocmds({ event = "WinResized" }))
  end)

  t.it("disable closes the screen", function()
    local jar = require("pantry.foyer.jar").new(require("pantry.foyer.screen"), tools(), Highlights.new())
    jar.setup({ autoopen = false, ignored = true })
    jar.open()
    local screen = vim.api.nvim_get_current_buf()

    jar.disable()

    eq(false, vim.api.nvim_buf_is_valid(screen))
  end)

  t.it("the default justfile pin uses J and leaves j unmapped", function()
    local fake = tools()
    local jar = require("pantry.foyer.jar").new(require("pantry.foyer.screen"), fake, Highlights.new())
    t.finally(jar.disable)
    jar.setup({ autoopen = false, ignored = true })

    jar.open()
    press("J")

    eq({ { "/work/pantry/justfile" } }, fake.opened)
    eq("", vim.fn.maparg("j", "n"))
  end)

  t.it("close puts back the buffer the screen replaced", function()
    local before = vim.api.nvim_get_current_buf()
    local jar = require("pantry.foyer.jar").new(require("pantry.foyer.screen"), tools(), Highlights.new())
    t.finally(jar.disable)
    jar.setup({ autoopen = false, ignored = true })
    jar.open()
    local screen = vim.api.nvim_get_current_buf()

    jar.close()

    eq({ before, false }, { vim.api.nvim_get_current_buf(), vim.api.nvim_buf_is_valid(screen) })
  end)

  t.it("showing the screen while it is shown keeps it, so q still goes back to the buffer before it", function()
    local before = vim.api.nvim_get_current_buf()
    show()
    local screen = vim.api.nvim_get_current_buf()
    show()
    eq(screen, vim.api.nvim_get_current_buf())
    press("q")
    eq(before, vim.api.nvim_get_current_buf())
  end)

  t.it("q opens an empty buffer when the buffer before it is gone", function()
    local before = vim.api.nvim_get_current_buf()
    show()
    local screen = vim.api.nvim_get_current_buf()
    vim.api.nvim_buf_delete(before, { force = true })
    press("q")
    eq(false, vim.api.nvim_buf_is_valid(screen))
    eq("", vim.api.nvim_buf_get_name(0))
  end)

  t.it("the screen cannot be edited, and is still redrawn", function()
    local fake = show()
    eq(false, vim.bo.modifiable)
    fake.answer("## main\0")
    eq({ "  pantry   /work/pantry", "   main " }, lines())
    eq(false, vim.bo.modifiable)
  end)

  local marks = function()
    return vim.tbl_map(function(mark)
      return { mark[2], mark[3], mark[4].end_col, mark[4].hl_group }
    end, vim.api.nvim_buf_get_extmarks(0, -1, 0, -1, { details = true }))
  end

  t.it("the highlights of the layout reach the buffer", function()
    resize(40, 1)
    show()
    eq({ { 0, 2, 8, "PantryFoyerTitle" }, { 0, 11, 23, "PantryFoyerPath" } }, marks())
  end)

  t.it("a redraw replaces the highlights of the draw before", function()
    resize(40, 2)
    local fake = show()
    fake.answer("## main\0")
    eq({ { 0, 2, 8, "PantryFoyerTitle" }, { 0, 11, 23, "PantryFoyerPath" }, { 1, 2, 8, "PantryFoyerBranch" } }, marks())
  end)

  local gutter = function()
    local window = vim.wo
    return { window.number, window.relativenumber, window.signcolumn, window.foldcolumn, window.list, window.cursorline }
  end

  local with_gutter = function()
    vim.wo.number, vim.wo.relativenumber, vim.wo.signcolumn = true, true, "yes"
    vim.wo.foldcolumn, vim.wo.list, vim.wo.cursorline = "1", true, true
  end

  t.it("the window shows no gutter while the screen is in it, and gets its own back after", function()
    with_gutter()
    show()
    eq({ false, false, "no", "0", false, false }, gutter())
    press("q")
    eq({ true, true, "yes", "1", true, true }, gutter())

    show({ pins = { r = "README.md" } }, tools({ open = vim.cmd.edit }))
    eq({ false, false, "no", "0", false, false }, gutter())
    press("r")
    eq("/work/pantry/README.md", vim.api.nvim_buf_get_name(0))
    eq({ true, true, "yes", "1", true, true }, gutter())
  end)

  t.it("the window shows nothing but the screen, and gets its own settings back after", function()
    local window = vim.wo
    local settings = function()
      return {
        window.cursorcolumn,
        window.colorcolumn,
        window.spell,
        window.wrap,
        window.statuscolumn,
        window.winbar,
        window.fillchars,
      }
    end
    vim.wo.cursorcolumn, vim.wo.colorcolumn, vim.wo.spell, vim.wo.wrap = true, "80", true, true
    vim.wo.statuscolumn, vim.wo.winbar, vim.wo.fillchars = "%l", "bar", "eob:~"
    local own = settings()

    show()
    local bare = settings()
    press("q")

    eq({ false, "", false, false, "", "", "eob: " }, bare)
    eq(own, settings())
  end)

  t.it("the screen is centred in its window", function()
    resize(40, 10)
    show({ width = 30 })
    local height = vim.api.nvim_win_get_height(0)
    local above = math.floor((height - 1) / 2)
    local drawn = vim.api.nvim_buf_get_lines(0, 0, -1, false)
    eq(above + 1, #drawn)
    eq("       pantry   /work/pantry", drawn[#drawn])
  end)

  t.it("the screen is centred again when its window changes size", function()
    resize(40, 10)
    show({ width = 30 })
    resize(50, 1)
    vim.cmd("doautocmd WinResized")
    eq({ "            pantry   /work/pantry" }, vim.api.nvim_buf_get_lines(0, 0, -1, false))
  end)

  t.it("a git answer and a resize while the screen is in another tab raise no error and are drawn", function()
    local fake = show()
    local screen = vim.api.nvim_get_current_buf()
    vim.cmd.tabnew()
    fake.answer("## main\0")
    vim.cmd("doautocmd WinResized")
    vim.cmd.tabprevious()
    eq(screen, vim.api.nvim_get_current_buf())
    eq({ "  pantry   /work/pantry", "   main " }, lines())
  end)

  t.it("the cursor sits on the first row when the screen opens and after a redraw", function()
    resize(40, 1)
    local fake = show({}, with_tasks())
    eq({ 4, 5 }, vim.api.nvim_win_get_cursor(0))
    fake.answer("## main\0 M one.lua\0")
    eq(true, vim.api.nvim_buf_get_lines(0, 4, 5, false)[1]:match("one%.lua") ~= nil)
    eq({ 5, 5 }, vim.api.nvim_win_get_cursor(0))
    vim.api.nvim_win_set_cursor(0, { 1, 0 })
    vim.cmd("doautocmd WinResized")
    eq({ 5, 5 }, vim.api.nvim_win_get_cursor(0))
  end)
end)
