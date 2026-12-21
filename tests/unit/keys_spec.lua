local t = require("test.testutil")
local keys = require("pantry.keys")
local eq = t.eq

local make_sut = function(buf)
  local maps = keys.new()
  maps.map("v", "gy", function() end, { buffer = buf })
  return maps
end

t.describe("owned keymaps", function()
  local buf
  t.before_each(function()
    buf = vim.api.nvim_create_buf(false, true)
  end)
  t.after_each(function()
    vim.api.nvim_buf_delete(buf, { force = true })
  end)

  t.it("unmapping a visual and select mapping leaves the user's visual replacement", function()
    local maps = make_sut(buf)
    vim.keymap.set("x", "gy", "p", { buffer = buf })

    maps.unmap()

    eq("p", vim.api.nvim_buf_get_keymap(buf, "x")[1].rhs)
    eq({}, vim.api.nvim_buf_get_keymap(buf, "s"))
  end)

  t.it("unmapping gives back the built-in mapping the key had", function()
    local maps = keys.new()
    maps.map("n", "Y", function() end, {})

    maps.unmap()

    eq("y$", vim.fn.maparg("Y", "n"))
  end)

  t.it("unmapping gives back the user's buffer-local Lua mapping", function()
    local mine = function() end
    vim.keymap.set("n", "gy", mine, { buffer = buf })
    local maps = keys.new()
    maps.map("n", "gy", function() end, { buffer = buf })

    maps.unmap()

    eq(mine, vim.api.nvim_buf_get_keymap(buf, "n")[1].callback)
  end)

  t.it("unmapping a key mapped twice gives back the mapping from before the first", function()
    local maps = keys.new()
    maps.map("n", "Y", function() end, {})
    maps.map("n", "Y", function() end, {})

    maps.unmap()

    eq("y$", vim.fn.maparg("Y", "n"))
  end)

  t.it("unmapping gives back the user's expression mapping as an expression", function()
    vim.keymap.set("n", "gy", function()
      return "x"
    end, { buffer = buf, expr = true })
    local maps = keys.new()
    maps.map("n", "gy", function() end, { buffer = buf })

    maps.unmap()

    eq(1, vim.api.nvim_buf_get_keymap(buf, "n")[1].expr)
  end)

  t.it("unmapping a key that had no mapping leaves it unmapped", function()
    local maps = keys.new()
    maps.map("n", "gy", function() end, { buffer = buf })

    maps.unmap()

    eq({}, vim.api.nvim_buf_get_keymap(buf, "n"))
  end)

  t.it("mapping a key looks up only that key, not every mapping of its mode", function()
    local listed = 0
    local list = vim.api.nvim_get_keymap
    vim.api.nvim_get_keymap = function(...)
      listed = listed + 1
      return list(...)
    end
    local maps = keys.new()

    local ok, err = pcall(maps.map, { "n", "x", "o" }, "gy", function() end, {})
    vim.api.nvim_get_keymap = list
    maps.unmap()

    assert(ok, err)
    eq(0, listed)
  end)

  t.it("unmapping a global key gives back the user's global mapping when the buffer maps the key too", function()
    vim.keymap.set("n", "gy", "p")
    vim.keymap.set("n", "gy", "x", { buffer = 0 })
    local maps = keys.new()
    maps.map("n", "gy", function() end, {})

    maps.unmap()
    vim.keymap.del("n", "gy", { buffer = 0 })
    local restored = vim.fn.maparg("gy", "n")
    pcall(vim.keymap.del, "n", "gy")

    eq("p", restored)
  end)

  t.it("unmapping keeps the mapping the user set while the key was mapped", function()
    vim.keymap.set("n", "gy", function() end, { buffer = buf })
    local maps = keys.new()
    maps.map("n", "gy", function() end, { buffer = buf })
    vim.keymap.set("n", "gy", "p", { buffer = buf })

    maps.unmap()

    eq("p", vim.api.nvim_buf_get_keymap(buf, "n")[1].rhs)
  end)

  t.it("unmapping leaves the key unmapped when the user removed it meanwhile", function()
    vim.keymap.set("n", "gy", function() end, { buffer = buf })
    local maps = keys.new()
    maps.map("n", "gy", function() end, { buffer = buf })
    vim.keymap.del("n", "gy", { buffer = buf })

    maps.unmap()

    eq({}, vim.api.nvim_buf_get_keymap(buf, "n"))
  end)

  t.it("unmapping gives back the user's mapping in each mode the key was mapped in", function()
    vim.keymap.set("n", "gy", "a", { buffer = buf })
    vim.keymap.set("x", "gy", "b", { buffer = buf })
    local maps = keys.new()
    maps.map({ "n", "x" }, "gy", function() end, { buffer = buf })

    maps.unmap()

    eq("a", vim.api.nvim_buf_get_keymap(buf, "n")[1].rhs)
    eq("b", vim.api.nvim_buf_get_keymap(buf, "x")[1].rhs)
  end)

  t.describe("two jars on one key", function()
    local user = "<Cmd>let g:user = 1<CR>"

    local two_jars = function()
      vim.keymap.set("n", "gy", user, { buffer = buf })
      return { keys.new(), keys.new() }
    end

    local set_up = function(jar)
      jar.unmap()
      jar.map("n", "gy", function() end, { buffer = buf })
    end

    t.it("give back the user's mapping when the first jar turns off first", function()
      local first, second = unpack(two_jars())
      set_up(first)
      set_up(second)

      first.unmap()
      second.unmap()

      eq(user, vim.api.nvim_buf_get_keymap(buf, "n")[1].rhs)
    end)

    t.it("give back the user's mapping when the second jar turns off first", function()
      local first, second = unpack(two_jars())
      set_up(first)
      set_up(second)

      second.unmap()
      first.unmap()

      eq(user, vim.api.nvim_buf_get_keymap(buf, "n")[1].rhs)
    end)

    t.it("give back the user's mapping after both jars are set up twice", function()
      local first, second = unpack(two_jars())
      for _ = 1, 2 do
        set_up(first)
        set_up(second)
      end

      first.unmap()
      second.unmap()

      eq(user, vim.api.nvim_buf_get_keymap(buf, "n")[1].rhs)
    end)
  end)
end)

local jar_over = function(mode, lhs)
  local maps = keys.new()
  maps.map(mode, lhs, function() end, {})
  maps.unmap()
end

local given_back = function(mode, user_lhs, jar_lhs)
  vim.keymap.set(mode, user_lhs, "p")
  jar_over(mode, jar_lhs)
  local back = vim.fn.maparg(user_lhs, mode)
  pcall(vim.keymap.del, mode, user_lhs)
  return back
end

t.describe("a jar's key over the user's global key", function()
  t.it("gives back the user's key when the jar spells it in another case", function()
    eq("p", given_back("n", "<C-A>", "<c-a>"))
  end)

  t.it("gives back the user's key when the jar names it with <leader>", function()
    vim.g.mapleader = ","
    local back = given_back("n", ",q", "<leader>q")
    vim.g.mapleader = nil

    eq("p", back)
  end)

  t.it("gives back the user's key that starts with <lt>", function()
    eq("p", given_back("n", "<lt>q", "<lt>q"))
  end)

  t.it("gives back the user's key with a | when the jar writes it as <Bar>", function()
    eq("p", given_back("n", "q|q", "q<Bar>q"))
  end)

  t.it("leaves an abbreviation of the same text alone and maps nothing in its place", function()
    vim.cmd("inoreabbrev gy foo")
    jar_over("i", "gy")
    local found = { vim.fn.maparg("gy", "i"), vim.fn.maparg("gy", "i", true) }
    vim.cmd("iunabbrev gy")

    eq({ "", "foo" }, found)
  end)

  t.it("gives back the user's visual and select key when the jar maps visual mode alone", function()
    vim.keymap.set("v", "gy", "p")
    jar_over("x", "gy")
    local found = { vim.fn.maparg("gy", "x"), vim.fn.maparg("gy", "s") }
    for _, mode in ipairs({ "v", "x", "s" }) do
      pcall(vim.keymap.del, mode, "gy")
    end

    eq({ "p", "p" }, found)
  end)

  t.it("gives back the user's visual and select key when the jar maps both", function()
    vim.keymap.set("v", "gy", "p")
    jar_over("v", "gy")
    local found = { vim.fn.maparg("gy", "x"), vim.fn.maparg("gy", "s") }
    for _, mode in ipairs({ "v", "x", "s" }) do
      pcall(vim.keymap.del, mode, "gy")
    end

    eq({ "p", "p" }, found)
  end)

  t.it("gives back the user's language key", function()
    eq("p", given_back("l", "gy", "gy"))
  end)

  t.it("gives back the user's insert and command-line key when the jar maps both", function()
    vim.keymap.set("!", "gy", "p")
    jar_over("!", "gy")
    local found = { vim.fn.maparg("gy", "i"), vim.fn.maparg("gy", "c") }
    for _, mode in ipairs({ "!", "i", "c" }) do
      pcall(vim.keymap.del, mode, "gy")
    end

    eq({ "p", "p" }, found)
  end)

  t.it("gives back the user's <Plug> key", function()
    eq("p", given_back("n", "<Plug>(pantry-test)", "<Plug>(pantry-test)"))
  end)

  t.it("gives back the user's <SNR> key", function()
    eq("p", given_back("n", "<SNR>1_probe", "<SNR>1_probe"))
  end)

  t.it("gives back every field of the user's Lua key", function()
    vim.api.nvim_set_keymap("n", "gy", "", {
      callback = function()
        return "x"
      end,
      expr = true,
      silent = true,
      nowait = true,
      desc = "mine",
      replace_keycodes = true,
    })
    local before = vim.fn.maparg("gy", "n", false, true)
    jar_over("n", "gy")
    local after = vim.fn.maparg("gy", "n", false, true)
    pcall(vim.keymap.del, "n", "gy")

    eq(before, after)
  end)

  t.it("gives back every field of the user's <script> key", function()
    vim.api.nvim_set_keymap("n", "gy", "p", { script = true, noremap = true })
    local before = vim.fn.maparg("gy", "n", false, true)
    jar_over("n", "gy")
    local after = vim.fn.maparg("gy", "n", false, true)
    pcall(vim.keymap.del, "n", "gy")

    eq(before, after)
  end)
end)
