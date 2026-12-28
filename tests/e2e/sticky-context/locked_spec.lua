local t = require("test.testutil")
local Helpers = require("tests.helpers")
local header = require("tests.helpers.sticky_header")
local n = Helpers.n
local eq = t.eq

t.describe("sticky-context header while Neovim lets nothing change", function()
  Helpers.new_child([[require("pantry.sticky-context").setup()]])

  t.before_each(function()
    header.open_source()
    header.scroll_to(6, 10)
  end)

  -- Runs `change` five times while a completion is computed, with a redraw after each.
  local during_completion = function(change)
    n.exec_lua(
      [[
      local change = loadstring(...)
      _G.complete = function(find_start)
        if find_start == 1 then
          return 0
        end
        local before = #vim.api.nvim_list_bufs()
        for _ = 1, 5 do
          change()
          vim.cmd("redraw!")
          vim.wait(20)
        end
        _G.opened = #vim.api.nvim_list_bufs() - before
        return { "word" }
      end
      vim.bo.completefunc = "v:lua.complete"
    ]],
      change
    )
    -- Only a redraw is left to catch up with.
    n.api.nvim_set_option_value("eventignore", "all", {})
    Helpers.type_keys("i<C-x><C-u>")
    t.retry(nil, 2000, function()
      eq("number", n.exec_lua("return type(_G.opened)"))
    end)
    Helpers.type_keys("<Esc>")
    n.command("redraw")
    return n.exec_lua("return _G.opened")
  end

  local messages = function()
    return n.api.nvim_exec2("messages", { output = true }).output
  end

  t.it("says nothing when a slow fact comes while a mapping waits for a key", function()
    n.exec_lua([[
      vim.keymap.set("n", "Q", function()
        _G.waiting = true
        vim.fn.getchar()
        _G.waiting = false
        return "<Ignore>"
      end, { expr = true })
    ]])
    n.command("redraw")
    header.scroll_to(6, 11)
    Helpers.type_keys("Q")
    vim.uv.sleep(300)
    Helpers.type_keys("x")
    t.retry(nil, 1000, function()
      eq(false, n.exec_lua("return _G.waiting"))
    end)

    eq("", messages())
  end)

  t.it("says nothing when a completion redraws, and catches up after it", function()
    during_completion([[
      if vim.fn.foldclosed(7) == -1 then
        vim.cmd("7,9fold")
      end
    ]])

    eq({ "", true }, { messages(), header.shows("  5 M.run", 500) })
  end)

  t.it("makes one buffer for a header that a completion lets it not open, and shows it after", function()
    header.scroll_to(1, 10)

    local opened = during_completion([[vim.fn.winrestview({ topline = 6 })]])

    eq({ "", 1, true }, { messages(), opened, header.shows("7 M.run", 500) })
  end)

  -- Runs `change` while a completion is computed, and waits there until Neovim refuses `call`. Gives
  -- whether it refused, whether it let `call` through later, and the messages.
  local refused_then_done = function(call, change)
    n.exec_lua(
      [[
      local call, change = ...
      _G.refused, _G.done = false, false
      local original = vim.api[call]
      vim.api[call] = function(...)
        local result = vim.F.pack_len(pcall(original, ...))
        if not result[1] then
          _G.refused = _G.refused or tostring(result[2]):find("E565:", 1, true) ~= nil
          error(result[2], 0)
        end
        _G.done = _G.refused
        return unpack(result, 2, result.n)
      end
      _G.complete = function(find_start)
        if find_start == 1 then
          return 0
        end
        loadstring(change)()
        vim.wait(3000, function()
          return _G.refused
        end, 5)
        return {}
      end
      vim.bo.completefunc = "v:lua.complete"
    ]],
      call,
      change
    )
    Helpers.type_keys("i<C-x><C-u>")
    t.retry(nil, 5000, function()
      eq(false, n.api.nvim_get_mode().blocking)
      eq(true, n.exec_lua("return _G.refused"))
    end)
    -- Only a second try of its own can draw now.
    n.api.nvim_set_option_value("eventignore", "all", {})
    local done = n.exec_lua("return vim.wait(1000, function() return _G.done end, 5)")
    return { done = done, messages = messages() }
  end

  local TRIGGERS = {
    ["the text changes"] = [[vim.api.nvim_exec_autocmds("TextChanged", { buffer = 0 })]],
    ["a language server detaches"] = [[
      vim.api.nvim_exec_autocmds("LspDetach", { buffer = 0, group = "pantry.sticky-context" })
    ]],
    ["a language server attaches"] = [[
      vim.api.nvim_exec_autocmds("LspAttach", { buffer = 0, group = "pantry.sticky-context" })
    ]],
    ["diagnostics arrive"] = [[
      vim.diagnostic.set(vim.api.nvim_create_namespace("test"), vim.api.nvim_get_current_buf(), { { lnum = 7, col = 0, message = "wrong" } })
    ]],
    ["the file is written"] = [[vim.api.nvim_exec_autocmds("BufWritePost", { buffer = 0 })]],
    ["the filetype is set"] = [[vim.api.nvim_exec_autocmds("FileType", { group = "pantry.sticky-context" })]],
    ["the window scrolls"] = [[vim.api.nvim_exec_autocmds("WinScrolled", {})]],
    ["the cursor moves"] = [[vim.api.nvim_exec_autocmds("CursorMoved", {})]],
    ["the cursor enters a window"] = [[vim.api.nvim_exec_autocmds("WinEnter", {})]],
    ["Neovim gets the focus"] = [[vim.api.nvim_exec_autocmds("FocusGained", {})]],
    ["the colorscheme changes"] = [[vim.api.nvim_exec_autocmds("ColorScheme", {})]],
    ["the focus jar changes the focus"] = [[
      vim.api.nvim_exec_autocmds("User", { pattern = "PantryFocus" })
    ]],
    ["a fold closes"] = [[vim.cmd("7,9fold | redraw")]],
  }
  for trigger, change in vim.spairs(TRIGGERS) do
    t.it("waits with the header when " .. trigger .. " during a completion", function()
      n.api.nvim_buf_set_name(0, n.fn.tempname() .. ".lua")

      eq({ done = true, messages = "" }, refused_then_done("nvim_buf_set_lines", change))
    end)
  end

  t.it("draws no header after you switch the jar off while one waits", function()
    n.exec_lua([[
      vim.bo.completefunc = "v:lua.complete"
      _G.complete = function(find_start)
        if find_start == 0 then
          vim.api.nvim_exec_autocmds("WinScrolled", {})
        end
        return find_start == 1 and 0 or {}
      end
      vim.api.nvim_create_autocmd("InsertLeave", { callback = require("pantry.sticky-context").disable })
    ]])

    Helpers.type_keys("i<C-x><C-u><Esc>")
    local drawn = header.shows("M.run", 300)

    eq({ false, "" }, { drawn, messages() })
  end)

  t.it("waits with the jump of a click until Neovim lets the cursor change windows", function()
    n.api.nvim_set_option_value("mouse", "a", {})
    local clicked = n.api.nvim_get_current_win()
    n.command("botright 4new")

    local result = refused_then_done(
      "nvim_set_current_win",
      ([[
        local mouse = { winid = %d, winrow = 1 }
        vim.fn.getmousepos = function() return mouse end
        vim.fn.maparg("<LeftMouse>", "n", false, true).callback()
      ]]):format(clicked)
    )

    eq({ done = true, messages = "" }, result)
    eq({ clicked, 3 }, { n.api.nvim_get_current_win(), n.api.nvim_win_get_cursor(clicked)[1] })
  end)

  -- Opens the first file of a project. A report counts only when it is newer than its source, so the files
  -- are written in order.
  local open_project = function(files, shown, prepare)
    n.exec_lua(
      [[
      local files = ...
      local root = vim.uv.fs_realpath(vim.fn.fnamemodify(vim.fn.tempname(), ":h")) .. "/project"
      for _, file in ipairs(files) do
        local name, lines = file[1], file[2]
        vim.fn.mkdir(vim.fs.dirname(root .. "/" .. name), "p")
        vim.fn.writefile(lines, root .. "/" .. name)
      end
      _G.replace = function(name, lines)
        vim.fn.writefile(lines, root .. "/" .. name .. ".new")
        assert(vim.uv.fs_rename(root .. "/" .. name .. ".new", root .. "/" .. name))
      end
      vim.cmd("edit! " .. root .. "/" .. files[1][1])
    ]],
      files
    )
    n.exec_lua(prepare or "")
    header.scroll_to(6, 10)
    eq(true, header.shows(shown, 5000))
  end

  t.it("waits with the header when a coverage report is replaced during a completion", function()
    open_project({
      { "main.lua", header.SOURCE },
      { ".git", {} },
      { "coverage/lcov.info", { "SF:main.lua", "DA:4,1", "DA:5,0", "DA:6,0", "end_of_record" } },
    }, "33% covered")

    local result = refused_then_done(
      "nvim_buf_set_lines",
      [[replace("coverage/lcov.info", { "SF:main.lua", "DA:4,1", "DA:5,1", "DA:6,0", "end_of_record" })]]
    )

    eq({ done = true, messages = "" }, result)
    eq(true, header.shows("66% covered", 2000))
  end)

  t.it("waits with the header when a test report is replaced during a completion", function()
    local report = function(status)
      local tests = { { name = "test_totals", filePath = "test_totals.py", status = status } }
      return { vim.json.encode({ results = { tests = tests } }) }
    end
    local test = { "def test_totals():" }
    for line = 2, 12 do
      test[line] = "    assert " .. line
    end
    open_project({
      { "test_totals.py", test },
      { ".pwe/ctrf-report.json", report("failed") },
    }, "\u{f0c3} \u{f00d}")

    local result = refused_then_done(
      "nvim_buf_set_lines",
      ("replace('.pwe/ctrf-report.json', { [==[%s]==] })"):format(report("passed")[1])
    )

    eq({ done = true, messages = "" }, result)
    eq(true, header.shows("\u{f0c3} \u{f00c}", 2000))
  end)

  t.it("waits with closing the file that a language server had to see", function()
    local shop = { "class Shop(Parent):", "    def pay(self):" }
    for line = 3, 12 do
      shop[line] = "        total = " .. line
    end
    local files = {
      { "shop.py", shop },
      { "parent.py", { "class Parent(Base):", "    pass" } },
      { "base.py", { "class Base:", "    def pay(self):", "        return 0" } },
      { ".git", {} },
    }
    -- The server holds back its answer about the parent until the test asks for it.
    local start_server = [[
      local root = vim.fs.dirname(vim.api.nvim_buf_get_name(0))
      local class = function(name)
        return {
          uri = "file://" .. root .. "/" .. name,
          range = { start = { line = 0, character = 6 }, ["end"] = { line = 0, character = 12 } },
        }
      end
      vim.lsp.start({
        name = "sticky-test",
        cmd = function(dispatch)
          local id = 0
          return {
            request = function(method, params, reply)
              id = id + 1
              local uri = params.textDocument and params.textDocument.uri or ""
              if method == "textDocument/definition" and vim.endswith(uri, "parent.py") then
                _G.answer = function()
                  reply(nil, class("base.py"))
                end
              else
                vim.schedule(function()
                  if method == "initialize" then
                    reply(nil, { capabilities = { definitionProvider = true } })
                  else
                    reply(nil, method == "textDocument/definition" and class("parent.py") or nil)
                  end
                end)
              end
              return true, id
            end,
            notify = function() return true end,
            is_closing = function() return false end,
            terminate = function() dispatch.on_exit(0, 0) end,
          }
        end,
      })
    ]]
    open_project(files, "def pay", start_server)
    t.retry(nil, 5000, function()
      eq("function", n.exec_lua("return type(_G.answer)"))
    end)

    local result = refused_then_done("nvim_buf_delete", "vim.schedule(_G.answer)")

    eq({ done = true, messages = "" }, result)
    eq(true, header.shows("overrides Base.pay", 2000))
    eq(-1, n.fn.bufnr("parent.py"))
  end)
end)
