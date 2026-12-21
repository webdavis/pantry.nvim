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
    pending = record("pending", given.pending or {}),
    update = record("update", {}),
    undo = record("undo", {}),
    clean = record("clean", {}),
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

t.describe("packtools window", function()
  local state

  t.after_each(function()
    state.close()
    -- Neovim never reaches SafeState in this runner, so matchparen's one-shot autocmds would stay waiting.
    vim.api.nvim_exec_autocmds("SafeState", {})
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
end)
