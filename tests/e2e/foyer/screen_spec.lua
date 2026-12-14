local t = require("test.testutil")
local Highlights = require("pantry.foyer.highlights")
local tools = require("tests.helpers.foyer").make_tools
local porcelain = require("tests.helpers.foyer").porcelain
local eq = t.eq

t.describe("foyer screen", function()
  local window
  local resize = function(width, height)
    vim.api.nvim_win_set_config(window, { width = width, height = height })
  end

  t.before_each(function()
    window = vim.api.nvim_open_win(0, true, { relative = "editor", row = 0, col = 0, width = 46, height = 22 })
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

  local PIN = { pins = { r = "README.md" } }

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
    while drawn[#drawn] == "" do
      table.remove(drawn)
    end
    return vim.tbl_map(function(line)
      return (line:gsub("^   ", ""))
    end, drawn)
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

  t.it("the screen is drawn in a scratch buffer", function()
    show(PIN)
    eq({ "pantry", "", "Project files", "r  README.md" }, lines())
    eq("nofile", vim.bo.buftype)
  end)

  t.it("the branch and the changed files appear when git answers", function()
    local fake = show()
    fake.answer(porcelain("main", ".M lua/one.lua"))
    eq({ "pantry   main", "", "Changed (1)", "1  M  lua/one.lua" }, lines())
  end)

  t.it("the lines of each change appear when git answers", function()
    local fake = show()
    fake.answer(porcelain("main", "MM lua/one.lua"))
    fake.asked.diff("4\t1\tlua/one.lua\0")
    fake.asked["diff --cached"]("1\t0\tlua/one.lua\0")
    eq("1  M  lua/one.lua                  +5 −1", lines()[4])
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

    show(PIN)

    eq({ "pantry://foyer", "pantry-foyer" }, { vim.fn.bufname(), vim.bo.filetype })
    eq(vim.api.nvim_buf_get_lines(0, 0, -1, false), seen)
  end)

  t.it("a file named foyer in the working folder does not stop the screen", function()
    vim.cmd.badd("foyer")

    show(PIN)

    eq("pantry://foyer", vim.fn.bufname())
  end)

  t.it("a screen that cannot be named leaves no buffer behind, and later answers try no more", function()
    local fake = tools()
    show(PIN, fake)
    local taken = vim.api.nvim_get_current_buf()
    vim.cmd.tabnew()
    vim.api.nvim_buf_del_var(taken, "pantry_foyer")
    local buffers = #vim.api.nvim_list_bufs()

    local ok = pcall(show, PIN, fake)
    fake.answer(porcelain("main"))

    eq({ false, buffers }, { ok, #vim.api.nvim_list_bufs() })
  end)

  t.it("showing the screen while another tab shows it moves it to this window", function()
    show(PIN)
    vim.cmd.tabnew()

    show(PIN)

    eq(1, #vim.tbl_filter(function(buf)
      return vim.bo[buf].filetype == "pantry-foyer"
    end, vim.api.nvim_list_bufs()))
    eq("pantry://foyer", vim.fn.bufname())
  end)

  t.it("an answer from git after the screen is gone is dropped", function()
    local fake = show()
    vim.cmd("bwipeout!")
    fake.answer(porcelain("main"))
  end)

  t.it("a row key opens the file of its row", function()
    local fake = show()
    fake.answer(porcelain("main", ".M one.lua", ".M two.lua"))
    press("2")
    press("1")
    eq({ { "/work/pantry/two.lua" }, { "/work/pantry/one.lua" } }, fake.opened)
  end)

  t.it("a digit whose row is gone after a redraw opens nothing", function()
    local fake = show()
    fake.answer(porcelain("main", ".M one.lua", ".M two.lua"))
    fake.answer(porcelain("main", ".M one.lua"))
    press("2")
    eq({}, fake.opened)
  end)

  t.it("every digit is mapped from the first paint, and a digit with no row does nothing", function()
    local fake = show(PIN)

    local mapped = vim.tbl_map(function(digit)
      return vim.fn.maparg(digit, "n", false, true).buffer
    end, { "1", "2", "3", "4", "5", "6", "7", "8", "9", "0" })
    press("5")

    eq({ 1, 1, 1, 1, 1, 1, 1, 1, 1, 1 }, mapped)
    eq({}, fake.opened)
  end)

  t.it("Enter opens the initially selected row", function()
    local fake = show()
    fake.answer(porcelain("main", ".M one.lua", ".M two.lua"))

    press("<CR>")

    eq({ { "/work/pantry/one.lua" } }, fake.opened)
  end)

  t.it("Enter opens the row selected after moving the cursor", function()
    local fake = show()
    fake.answer(porcelain("main", ".M one.lua", ".M two.lua"))
    move("j")

    press("<CR>")

    eq({ { "/work/pantry/two.lua" } }, fake.opened)
  end)

  t.it("the cursor moves only between rows", function()
    resize(40, 28)
    local fake = with_tasks()
    fake.status = porcelain("main", ".M one.lua", ".M two.lua")
    show({}, fake)
    local row_of = function()
      local line = vim.api.nvim_get_current_line()
      return { line:match("^%s*(%d)  "), vim.api.nvim_win_get_cursor(0)[2] }
    end

    local visited = { row_of() }
    for _, key in ipairs({ "j", "j", "k", "G", "gg", "$" }) do
      move(key)
      table.insert(visited, row_of())
    end

    eq({ { "1", 3 }, { "2", 3 }, { "3", 3 }, { "2", 3 }, { "3", 3 }, { "1", 3 }, { "1", 3 } }, visited)
  end)

  local current_marks = function()
    local namespace = vim.api.nvim_get_namespaces()["pantry.foyer.current"]
    return vim.tbl_map(function(mark)
      local details = mark[4]
      return { mark[2], mark[3], details.end_col, details.hl_group, details.virt_text, details.virt_text_win_col }
    end, vim.api.nvim_buf_get_extmarks(0, namespace, 0, -1, { details = true }))
  end

  t.it("the row under the cursor is lit across the width of the screen", function()
    local fake = show()
    fake.answer(porcelain("main", ".M one.lua", ".M two.lua"))
    local line = vim.api.nvim_win_get_cursor(0)[1] - 1
    local length = #vim.api.nvim_get_current_line()

    eq({
      { line, 0, nil, nil, { { string.rep(" ", 43 - length), "PantryFoyerCursorRow" } }, length },
      { line, 3, length, "PantryFoyerCursorRow" },
    }, current_marks())
    move("j")
    eq(line + 1, current_marks()[1][1])
  end)

  t.it("the open tasks of the task file are drawn", function()
    show({}, with_tasks())
    eq({ "Tasks  TASKS.md", "1  Write the docs" }, vim.list_slice(lines(), 3))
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
    show({ pins = PIN.pins, tasks = { source = { "chores" }, title = "Tasks", limit = 3 } }, fake)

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
      pins = PIN.pins,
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
    fake.answer(porcelain("main"))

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
    fake.finish()
    eq("Tasks  chores", lines()[3])
    press("<CR>")
    eq({ { 7, "/work/pantry" } }, opened)
  end)

  t.it("a failing source command shows what failed on one dim line, and the screen still draws", function()
    local fake = with_command({ code = 2, stdout = "", stderr = "no such project\n" })
    show({ pins = PIN.pins, tasks = { limit = 3, title = "Tasks", source = { "chores", "list" } } }, fake)
    fake.finish()
    fake.answer(porcelain("main"))
    eq({ "Tasks  chores", "   chores failed with exit code 2: no s…" }, vim.list_slice(lines(), 3, 4))
  end)

  t.it(
    "with ignored = false, recent files appear once git says which it ignores, and a failed answer keeps them all",
    function()
      local fake = tools({
        status = porcelain("main"),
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
      fake.say_ignored({ ["/work/pantry/build.log"] = true })
      eq({ "Recent", "1  one.lua" }, vim.list_slice(lines(), 3))
      fake.say_ignored(nil)
      eq({ "Recent", "2  build.log", "1  one.lua" }, vim.list_slice(lines(), 3))
    end
  )

  t.it("a section too long for the window is cut, and its last row shows the rest", function()
    resize(46, 10)
    local files = {}
    for index = 1, 13 do
      table.insert(files, ".M " .. index .. ".lua")
    end
    local fake = tools()
    fake.status = porcelain("main", unpack(files))
    show({ limit = 20, hint = true }, fake)
    local cut = lines()

    move("G")
    press("<CR>")

    eq({ "pantry   main", "Changed (6 of 13)", "1  M  1.lua" }, vim.list_slice(cut, 1, 3))
    eq({ "   7 more" }, vim.list_slice(cut, 9))
    eq({ "Changed (13)", "7  M  7.lua" }, { lines()[2], vim.trim(vim.api.nvim_get_current_line()) })
    eq("0  M  10.lua", lines()[12])
  end)

  local footer = function()
    for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
      local config = vim.api.nvim_win_get_config(win)
      if config.relative == "win" and config.win == window then
        local text = vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(win), 0, 1, false)[1]
        return {
          row = config.row,
          col = config.col,
          width = config.width,
          text = text,
          focusable = config.focusable,
          win = win,
        }
      end
    end
  end

  t.it("the footer sits under the rows, and stays on the last line of a window too short for them", function()
    local fake = tools()
    fake.status = porcelain("main", ".M one.lua")
    show({ hint = true }, fake)
    local under = footer()
    resize(46, 4)
    vim.cmd("doautocmd WinResized")

    under.win = nil
    eq({ row = 6, col = 3, width = 40, text = "q close   Enter open   j/k select", focusable = false }, under)
    eq({ 3, "q close   Enter open   j/k select" }, { footer().row, footer().text })
  end)

  t.it("the footer comes back when its window is closed, as :only closes it", function()
    show({ hint = true, pins = PIN.pins })

    vim.api.nvim_win_close(footer().win, true)
    vim.wait(100, function()
      return footer() ~= nil
    end)

    eq("q close   Enter open   j/k select", (footer() or {}).text)
  end)

  t.it("the footer keeps one highlight however often it is placed again", function()
    show({ hint = true, pins = PIN.pins })

    for _ = 1, 8 do
      vim.api.nvim_exec_autocmds("WinScrolled", {})
    end
    local buf = vim.api.nvim_win_get_buf(footer().win)

    eq(1, #vim.api.nvim_buf_get_extmarks(buf, -1, 0, -1, {}))
  end)

  t.it("a redraw shows the header again when the selected row fits with it", function()
    resize(46, 8)
    local fake = tools()
    fake.status = porcelain("main", ".M one.lua", ".M two.lua", ".M three.lua")
    show({ hint = true, pins = { r = "README.md", a = "AGENTS.md", t = "TASKS.md" } }, fake)
    vim.fn.winrestview({ topline = 4 })

    vim.cmd("doautocmd WinResized")

    eq(1, vim.fn.line("w0"))
  end)

  t.it("the footer goes with the screen", function()
    show({ hint = true, pins = PIN.pins })

    press("q")

    eq(nil, footer())
  end)

  t.it("with nothing to choose, :Foyer says so and keeps the buffer", function()
    local before = vim.api.nvim_get_current_buf()
    local fake = tools({ status = porcelain("main") })
    fake.notify = function(message)
      fake.said = message
    end

    show({}, fake)

    eq({ before, "No project items" }, { vim.api.nvim_get_current_buf(), fake.said })
  end)

  t.it("with nothing to choose at start, the screen stays away without a word", function()
    local before = vim.api.nvim_get_current_buf()
    local fake = tools({ status = porcelain("main") })
    fake.notify = function(message)
      fake.said = message
    end

    require("pantry.foyer.screen").show(
      { limit = 9, width = 40, hint = true, untracked = true, tasks = false, pins = {}, actions = {} },
      fake,
      true
    )

    eq({ before, nil }, { vim.api.nvim_get_current_buf(), fake.said })
  end)

  t.it("with nothing to choose until a slow task program answers, the screen opens when it brings tasks", function()
    local before = vim.api.nvim_get_current_buf()
    local fake = with_command({ code = 0, stdout = '[{"text": "Fix the exit", "path": "TASKS.md"}]', stderr = "" })
    fake.status = porcelain("main")
    show({ tasks = { limit = 3, title = "Tasks", source = { "chores" } } }, fake)
    local waiting = vim.api.nvim_get_current_buf()

    fake.finish()

    eq(before, waiting)
    eq({ "pantry   main", "", "Tasks  chores", "1  Fix the exit" }, lines())
  end)

  t.it("a screen that has to wait for tasks does not open once the user has left normal mode", function()
    local before = vim.api.nvim_get_current_buf()
    local fake = with_command({ code = 0, stdout = '[{"text": "Fix the exit", "path": "TASKS.md"}]', stderr = "" })
    fake.status = porcelain("main")
    show({ tasks = { limit = 3, title = "Tasks", source = { "chores" } } }, fake)

    fake.mode = function()
      return "i"
    end
    fake.finish()

    eq(before, vim.api.nvim_get_current_buf())
  end)

  t.it("disable stops a screen that waits for tasks from opening", function()
    local before = vim.api.nvim_get_current_buf()
    local fake = with_command({ code = 0, stdout = '[{"text": "Fix the exit", "path": "TASKS.md"}]', stderr = "" })
    fake.status = porcelain("main")
    local jar = require("pantry.foyer.jar").new(require("pantry.foyer.screen"), fake, Highlights.new())
    t.finally(jar.disable)
    jar.setup({ autoopen = false, ignored = true, pins = false, tasks = { source = { "chores" } } })
    jar.open()

    jar.disable()
    fake.finish()

    eq(before, vim.api.nvim_get_current_buf())
  end)

  t.it("while tasks are on their way, the screen keeps room for them, so their late arrival scrolls nothing", function()
    resize(46, 12)
    local stdout =
      '[{"text": "One", "path": "T.md"}, {"text": "Two", "path": "T.md"}, {"text": "Three", "path": "T.md"}]'
    local fake = with_command({ code = 0, stdout = stdout, stderr = "" })
    fake.status = porcelain("main", ".M one.lua", ".M two.lua")
    show({ hint = true, pins = PIN.pins, tasks = { limit = 3, title = "Tasks", source = { "chores" } } }, fake)
    move("G")

    fake.finish()

    eq({ 1, "r  README.md" }, { vim.fn.line("w0"), vim.trim(vim.api.nvim_get_current_line()) })
    eq({ "Tasks (1 of 3)  chores", "3  One", "   2 more" }, vim.list_slice(lines(), 6, 8))
  end)

  t.it("the first paint waits at most 150 ms for git status, so it already shows the changed files", function()
    local fake = tools()
    fake.wait = function(timeout, is_ready)
      fake.waited = timeout
      fake.answer(porcelain("main", ".M one.lua"))
      return is_ready()
    end
    local painted
    local autocmd = vim.api.nvim_create_autocmd("FileType", {
      pattern = "pantry-foyer",
      callback = function()
        painted = vim.api.nvim_buf_get_lines(0, 0, -1, false)
      end,
    })
    t.finally(function()
      vim.api.nvim_del_autocmd(autocmd)
    end)

    show({}, fake)

    eq(150, fake.waited)
    eq(painted, vim.api.nvim_buf_get_lines(0, 0, -1, false))
    eq({ "pantry   main", "", "Changed (1)", "1  M  one.lua" }, lines())
  end)

  t.it("tasks that arrive late take digits not yet shown, and the selection stays on its row", function()
    local fake = with_command({ code = 0, stdout = '[{"text": "Fix the exit", "path": "TASKS.md"}]', stderr = "" })
    fake.status = porcelain("main")
    fake.recent = function()
      return { "/work/pantry/one.lua", "/work/pantry/two.lua" }
    end
    show(
      { ignored = true, pins = { r = "README.md" }, tasks = { limit = 3, title = "Tasks", source = { "chores" } } },
      fake
    )
    move("j")
    move("j")
    local before = lines()

    fake.finish()

    eq({ "1  one.lua", "2  two.lua", "", "Project files", "r  README.md" }, vim.list_slice(before, 4))
    eq(
      { "1  one.lua", "2  two.lua", "", "Tasks  chores", "3  Fix the exit", "", "Project files", "r  README.md" },
      vim.list_slice(lines(), 4)
    )
    eq("r  README.md", vim.trim(vim.api.nvim_get_current_line()))
  end)

  t.it("when the selected row goes away, the selection moves to the nearest row", function()
    local paths = { "/work/pantry/1.lua", "/work/pantry/2.lua", "/work/pantry/3.lua" }
    local gone = false
    local fake = tools({
      status = porcelain("main"),
      recent = function()
        return paths
      end,
      exists = function(path)
        return path ~= paths[2] or not gone
      end,
    })
    show({ tasks = false, ignored = true }, fake)
    move("j")

    gone = true
    fake.answer(porcelain("main"))

    eq("3  3.lua", vim.trim(vim.api.nvim_get_current_line()))
  end)

  t.it("a recent file removed before Git answers does not keep its digit", function()
    local gone = "/work/pantry/gone.lua"
    local kept = "/work/pantry/kept.lua"
    local deleted = false
    local reply
    local fake = tools({
      status = porcelain("main"),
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
    show({ tasks = false, pins = PIN.pins }, with_tasks())
    eq({ "pantry", "", "Project files", "r  README.md" }, lines())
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
    show({ pins = { w = "WIKI.md" } }, fake)

    exists = false
    fake.answer(porcelain("main"))
    press("w")

    eq({}, fake.opened)
  end)

  t.it("pins and actions are chosen with j, k and Enter, like every other row", function()
    local ran = 0
    local fake = show({
      pins = { r = "README.md" },
      actions = {
        n = {
          desc = "new file",
          action = function()
            ran = ran + 1
          end,
        },
      },
    })
    local first = vim.api.nvim_get_current_line()

    press("<CR>")
    move("j")
    press("<CR>")

    eq({ "r  README.md", { { "/work/pantry/README.md" } }, 1 }, { vim.trim(first), fake.opened, ran })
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
    show(PIN)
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
    show(PIN)
    local screen = vim.api.nvim_get_current_buf()
    vim.api.nvim_buf_delete(before, { force = true })
    press("q")
    eq(false, vim.api.nvim_buf_is_valid(screen))
    eq("", vim.api.nvim_buf_get_name(0))
  end)

  t.it("the screen cannot be edited, and is still redrawn", function()
    local fake = show(PIN)
    eq(false, vim.bo.modifiable)
    fake.answer(porcelain("main"))
    eq({ "pantry   main", "", "Project files", "r  README.md" }, lines())
    eq(false, vim.bo.modifiable)
  end)

  local marks = function()
    return vim.tbl_map(function(mark)
      return { mark[2], mark[3], mark[4].end_col, mark[4].hl_group }
    end, vim.api.nvim_buf_get_extmarks(0, vim.api.nvim_get_namespaces()["pantry.foyer"], 0, -1, { details = true }))
  end

  t.it("the highlights of the layout reach the buffer, and a redraw replaces them", function()
    local fake = show(PIN)
    local first = marks()

    fake.answer(porcelain("main"))

    eq({ { 1, 3, 9, "PantryFoyerTitle" }, { 3, 3, 16, "PantryFoyerTitle" } }, first)
    eq(
      { { 1, 3, 9, "PantryFoyerTitle" }, { 1, 12, 16, "PantryFoyerContext" }, { 3, 3, 16, "PantryFoyerTitle" } },
      marks()
    )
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
    show(PIN)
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

    show(PIN)
    local bare = settings()
    press("q")

    eq({ false, "", false, false, "", "", "eob: " }, bare)
    eq(own, settings())
  end)

  t.it("the screen starts near the top, in the middle of a wide window", function()
    resize(70, 30)

    show(PIN)

    eq({ "", string.rep(" ", 15) .. "pantry" }, vim.api.nvim_buf_get_lines(0, 0, 2, false))
  end)

  t.it("the screen moves to the middle again when its window changes size", function()
    resize(70, 30)
    show(PIN)

    resize(60, 30)
    vim.cmd("doautocmd WinResized")

    eq(string.rep(" ", 10) .. "pantry", vim.api.nvim_buf_get_lines(0, 1, 2, false)[1])
  end)

  t.it("a git answer and a resize while the screen is in another tab raise no error and are drawn", function()
    local fake = show(PIN)
    local screen = vim.api.nvim_get_current_buf()
    vim.cmd.tabnew()
    fake.answer(porcelain("main"))
    vim.cmd("doautocmd WinResized")
    vim.cmd.tabprevious()
    eq(screen, vim.api.nvim_get_current_buf())
    eq({ "pantry   main", "", "Project files", "r  README.md" }, lines())
  end)

  t.it("the cursor starts on the first row, and stays on that row's target through a redraw", function()
    local fake = show({}, with_tasks())
    local first = vim.api.nvim_win_get_cursor(0)

    fake.answer(porcelain("main", ".M one.lua"))
    local after_git = vim.trim(vim.api.nvim_get_current_line())
    vim.api.nvim_win_set_cursor(0, { 1, 0 })
    vim.cmd("doautocmd WinResized")

    eq({ 5, 3 }, first)
    eq({ "1  Write the docs", "1  Write the docs" }, { after_git, vim.trim(vim.api.nvim_get_current_line()) })
  end)
end)
