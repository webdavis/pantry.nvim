local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools")
end

local next_tick = function()
  local ticked = false
  vim.schedule(function()
    ticked = true
  end)
  vim.wait(1000, function()
    return ticked
  end)
end

t.describe("keytools jar prefixes", function()
  t.after_each(function()
    make_sut().disable()
  end)

  t.it("leaves Neovim's mappings exactly as they were before setup on disable", function()
    local keytools = make_sut()
    local all = function()
      local found = {}
      for _, mode in ipairs({ "n", "x", "o" }) do
        vim.list_extend(found, vim.api.nvim_get_keymap(mode))
        vim.list_extend(found, vim.api.nvim_buf_get_keymap(0, mode))
      end
      return vim.tbl_map(function(mapping)
        return table.concat({ mapping.mode, mapping.lhs, mapping.buffer, mapping.desc or "" }, " ")
      end, found)
    end
    local before = all()
    keytools.setup({ menu = true })
    vim.api.nvim_exec_autocmds("SafeState", {})
    local during = #all()

    keytools.disable()

    t.eq(before, all())
    t.eq(true, during > #before)
  end)

  t.it("leaves one copy of each prefix mapping and autocommand when setup runs again", function()
    local keytools = make_sut()
    keytools.setup({ menu = true })
    vim.api.nvim_exec_autocmds("SafeState", {})
    local once =
      { #vim.api.nvim_buf_get_keymap(0, "n"), #vim.api.nvim_get_autocmds({ group = "pantry.keytools.prefix" }) }

    keytools.setup({ menu = true })
    vim.api.nvim_exec_autocmds("SafeState", {})

    t.eq(
      once,
      { #vim.api.nvim_buf_get_keymap(0, "n"), #vim.api.nvim_get_autocmds({ group = "pantry.keytools.prefix" }) }
    )
  end)

  t.it("works out the prefix keys after setup returns, in time for the first key pressed", function()
    local keytools = make_sut()
    local list_runtime_paths, named = vim.api.nvim_list_runtime_paths, false
    t.finally(function()
      vim.api.nvim_list_runtime_paths = list_runtime_paths
    end)
    vim.api.nvim_list_runtime_paths = function()
      named = true
      return list_runtime_paths()
    end

    keytools.setup({ menu = true })
    local during = named
    vim.api.nvim_list_runtime_paths = list_runtime_paths
    next_tick()
    vim.api.nvim_exec_autocmds("SafeState", {})

    t.eq({ false, "keytools prefix" }, { during, vim.fn.maparg("g", "n", false, true).desc })
  end)

  t.it("sets no prefix mapping on an excluded key", function()
    local keytools = make_sut()

    keytools.setup({ menu = true, exclude = { "z" } })
    next_tick()

    t.eq({ "", "keytools prefix" }, { vim.fn.maparg("z", "n"), vim.fn.maparg("g", "n", false, true).desc })
  end)

  t.it("makes a key a prefix once the changes after a mapping that starts with it is added settle", function()
    local keytools = make_sut()
    keytools.setup({ menu = true })
    next_tick()

    vim.keymap.set("n", "Qx", "x")
    vim.api.nvim_exec_autocmds("User", { pattern = "LatePlugin" })
    local at_once = vim.fn.maparg("Q", "n", false, true).desc
    vim.wait(1000, function()
      return vim.fn.maparg("Q", "n", false, true).desc ~= nil
    end)
    local desc = vim.fn.maparg("Q", "n", false, true).desc
    vim.keymap.del("n", "Qx")

    t.eq({ nil, "keytools prefix" }, { at_once, desc })
  end)

  t.it("works the prefix keys out once after 41 plugins load one per tick", function()
    local keytools = make_sut()
    local prefix = require("pantry.keytools.adapters.prefix")
    local update, updates = prefix.update, 0
    t.finally(function()
      prefix.update = update
    end)
    keytools.setup({ menu = true })
    next_tick()
    prefix.update = function(...)
      updates = updates + 1
      return update(...)
    end

    for _ = 1, 41 do
      vim.api.nvim_exec_autocmds("User", { pattern = "LatePlugin" })
      next_tick()
    end
    vim.wait(1000, function()
      return updates > 0
    end)
    vim.wait(100, function()
      return false
    end)

    t.eq(1, updates)
  end)

  t.it("works the prefix keys out again at once on refresh, dropping a key nothing follows any more", function()
    local keytools = make_sut()
    keytools.setup({ menu = true })

    vim.keymap.set("n", "Qy", "x")
    keytools.refresh()
    local added = vim.fn.maparg("Q", "n", false, true).desc
    vim.keymap.del("n", "Qy")
    keytools.refresh()

    t.eq({ "keytools prefix", "" }, { added, vim.fn.maparg("Q", "n") })
  end)
end)
