local t = require("test.testutil")

local fake_actions = function(given)
  local calls = {}
  local record = function(name, answer)
    return function(...)
      calls[#calls + 1] = { name, ... }
      return answer
    end
  end
  local actions = {
    list = function()
      return given.list or {}
    end,
    health = function()
      return given.health or {}
    end,
    pending = function()
      calls[#calls + 1] = { "pending" }
      local co = coroutine.running()
      vim.schedule(function()
        coroutine.resume(co)
      end)
      coroutine.yield()
      return given.pending or {}
    end,
    update = record("update", given.updated or {}),
    undo = record("undo", {}),
    clean = record("clean", {}),
    times = function()
      return given.times or {}
    end,
    size = function()
      given.measured = true
      return given.size or {}
    end,
    log = function()
      return {}
    end,
  }
  return actions, calls
end

local open = function(actions)
  local keys = require("pantry.packtools.adapters.window_keys").new(actions, function() end)
  return require("pantry.packtools.adapters.window").open(actions, keys)
end

local press = function(lhs)
  vim.fn.maparg(lhs, "n", false, true).callback()
end

local lines = function(state)
  return vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(state.body), 0, -1, false)
end

local cursor_on = function(state, text)
  for i, line in ipairs(lines(state)) do
    if line:find(text, 1, true) then
      return vim.api.nvim_win_set_cursor(state.body, { i, 0 })
    end
  end
  error("no line holds " .. text)
end

local confirming = function(answer, run)
  local real_confirm, real_notify = vim.fn.confirm, vim.notify
  vim.fn.confirm, vim.notify = function()
    return answer
  end, function() end
  local ok, wrong = pcall(run)
  vim.fn.confirm, vim.notify = real_confirm, real_notify
  assert(ok, wrong)
end

local PENDING =
  { { plugin = "oil", commits = 2 }, { plugin = "xcode", commits = 1 }, { plugin = "flash", commits = 3 } }
local LIST = { { name = "oil" }, { name = "xcode", hold = "until the fix" }, { name = "flash" } }

local fetched = function(actions)
  local opened = open(actions)
  press("]v")
  vim.wait(1000, function()
    return #lines(opened) > 1
  end)
  return opened
end

t.describe("packtools window", function()
  local state

  t.after_each(function()
    state.close()
    -- Neovim never reaches SafeState in this runner, so matchparen's one-shot autocmds would stay waiting.
    vim.api.nvim_exec_autocmds("SafeState", {})
  end)

  t.it("keeps the list border off the legend when floats default to rounded borders", function()
    local previous = vim.o.winborder
    vim.o.winborder = "rounded"
    state = open(fake_actions({ list = LIST }))
    vim.o.winborder = previous

    for _ = 1, 3 do
      t.eq("none", vim.api.nvim_win_get_config(state.body).border)
      press("]v")
    end
  end)

  t.it("opens before it measures the plugins on disk, then shows their sizes and load times", function()
    local given = {
      list = { { name = "oil", when = "startup", loaded = true } },
      times = { { plugin = "oil", ms = 2 } },
      size = { { plugin = "oil", bytes = 1048576 }, { plugin = "total", bytes = 1048576 } },
    }
    state = open(fake_actions(given))
    local opened = given.measured == true

    vim.wait(1000, function()
      return given.measured == true
    end)
    local frame = vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(state.frame), 0, 1, false)[1]

    t.eq({ false, " 1 plugins  ·  1.0M on disk  ·  startup 2.0 ms" }, { opened, frame })
  end)

  t.it("shows the health problems in the health view and changes nothing on the way", function()
    local actions, calls = fake_actions({ health = { { plugin = "gone", message = "is not installed" } } })
    state = open(actions)

    press("[v")

    t.eq({ "health", true, {} }, {
      state.name(),
      vim.iter(lines(state)):any(function(line)
        return line:find("gone", 1, true) ~= nil
      end),
      calls,
    })
  end)

  t.it("gives the health view its own keys and none of the plugins view's", function()
    state = open(fake_actions({}))

    press("[v")

    t.eq({ "", "", true, true }, {
      vim.fn.maparg("x", "n"),
      vim.fn.maparg("u", "n"),
      vim.fn.maparg("r", "n") ~= "",
      vim.fn.maparg("gf", "n") ~= "",
    })
  end)

  t.it("opens without fetching and fetches the new commits only once the update view shows", function()
    local actions, calls = fake_actions({ pending = PENDING, list = LIST })
    state = open(actions)
    local opened = vim.deepcopy(calls)

    press("]v")
    local entered = lines(state)[1]
    vim.wait(1000, function()
      return #lines(state) > 1
    end)

    t.eq({ {}, "── fetching ──", { { "pending" } } }, { opened, entered, calls })
  end)

  t.it("never updates a plugin with nothing new from the update view", function()
    local actions, calls = fake_actions({ pending = PENDING, list = vim.list_extend({ { name = "mini" } }, LIST) })
    state = fetched(actions)

    cursor_on(state, "mini")
    confirming(1, function()
      press("u")
    end)

    t.eq({ { "pending" } }, calls)
  end)

  t.it("never updates a held plugin", function()
    local actions, calls = fake_actions({ pending = PENDING, list = LIST })
    state = fetched(actions)

    cursor_on(state, "xcode")
    confirming(1, function()
      press("u")
    end)

    t.eq({ { "pending" } }, calls)
  end)

  t.it("updates one plugin only once asked to confirm", function()
    local actions, calls = fake_actions({ pending = PENDING, list = LIST })
    state = fetched(actions)

    cursor_on(state, "oil")
    confirming(2, function()
      press("u")
    end)
    confirming(1, function()
      press("u")
    end)

    t.eq({ { "pending" }, { "update", { "oil" } } }, calls)
  end)

  t.it("keeps the cursor on the plugin it was on when skipping moves its row", function()
    state = fetched(fake_actions({ pending = PENDING, list = LIST }))

    cursor_on(state, "oil")
    press("s")

    t.eq("oil", state.plugin().name)
  end)

  t.it("applies all the updates except the held and the skipped ones", function()
    local actions, calls = fake_actions({ pending = PENDING, list = LIST })
    state = fetched(actions)

    cursor_on(state, "flash")
    press("s")
    confirming(1, function()
      press("U")
    end)

    t.eq({ { "pending" }, { "update", { "oil" } } }, calls)
  end)

  t.it("keeps among the pending updates a plugin the update did not move", function()
    state = fetched(fake_actions({
      pending = PENDING,
      list = LIST,
      updated = {
        { plugin = "oil", from = "a", to = "b" },
        { plugin = "flash", message = "1 new commit, the first qualifies in 2 days" },
      },
    }))

    confirming(1, function()
      press("U")
    end)

    t.eq(
      { "xcode", "flash" },
      vim.tbl_map(function(row)
        return row.plugin
      end, state.pending)
    )
  end)

  t.it("changes no plugin from the plugins view while the update check is still fetching", function()
    local actions, calls = fake_actions({ pending = PENDING, list = LIST })
    state = open(actions)
    press("]v")
    press("[v")

    cursor_on(state, "oil")
    confirming(1, function()
      press("u")
      press("x")
    end)

    t.eq({ { "pending" } }, calls)
  end)

  t.it("checks again for new commits after a change from the plugins view", function()
    local actions, calls = fake_actions({ pending = PENDING, list = LIST })
    state = fetched(actions)
    press("[v")

    cursor_on(state, "oil")
    confirming(1, function()
      press("u")
    end)
    press("]v")
    vim.wait(1000, function()
      return state.pending ~= nil
    end)

    t.eq({ { "pending" }, { "update", { "oil" } }, { "pending" } }, calls)
  end)

  t.it("asks before it updates a plugin from the plugins view", function()
    local actions, calls = fake_actions({ list = { { name = "oil", state = "installed" } } })
    state = open(actions)

    cursor_on(state, "oil")
    confirming(2, function()
      press("u")
    end)
    confirming(1, function()
      press("u")
    end)

    t.eq({ { "update", { "oil" } } }, calls)
  end)

  t.it("never updates a held plugin from the plugins view", function()
    local actions, calls = fake_actions({ list = { { name = "xcode", state = "installed", hold = "until the fix" } } })
    state = open(actions)

    cursor_on(state, "xcode")
    confirming(1, function()
      press("u")
    end)

    t.eq({}, calls)
  end)
end)

t.describe("packtools window at a narrow width", function()
  local state, columns

  t.before_each(function()
    columns = vim.o.columns
    vim.o.columns = 44
  end)

  t.after_each(function()
    state.close()
    vim.o.columns = columns
    vim.api.nvim_exec_autocmds("SafeState", {})
  end)

  t.it("fits every row to the window, moves a note that does not fit under its row and acts from any line", function()
    local log = { { rev = "abcdef0123", subject = "feat!: drop the v1 keymap preset and every old option" } }
    local actions = fake_actions({
      pending = { { plugin = "a-very-long-plugin-name.nvim", commits = 1, log = log, breaking = true } },
      list = { { name = "a-very-long-plugin-name.nvim", hold = "until the upstream fix is released" } },
    })
    state = fetched(actions)
    local width = vim.api.nvim_win_get_width(state.body)

    cursor_on(state, "held until")
    confirming(1, function()
      press("s")
    end)

    t.eq({ {}, true }, {
      vim.tbl_filter(function(line)
        return vim.fn.strdisplaywidth(line) > width
      end, lines(state)),
      state.skipped["a-very-long-plugin-name.nvim"],
    })
  end)
end)
