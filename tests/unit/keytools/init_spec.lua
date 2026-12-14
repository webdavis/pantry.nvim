local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools")
end

local health_lines = function(keytools)
  local real = vim.health
  local lines = {}
  local record = function(level)
    return function(message)
      lines[#lines + 1] = level .. " " .. message
    end
  end
  vim.health = { ok = record("ok"), warn = record("warn"), info = record("info") }
  local ok, problem = pcall(keytools.health)
  vim.health = real
  assert(ok, problem)
  return lines
end

local mapped = {}

local recorded_keys = function()
  return vim.tbl_map(function(set)
    return set.mode .. " " .. set.keys
  end, require("pantry.keytools.adapters.recorder").sets())
end

local press_prefix = function(key, after)
  vim.api.nvim_feedkeys(vim.keycode(after), "n", false)
  vim.fn.maparg(key, "n", false, true).callback()
  vim.api.nvim_feedkeys("", "x", false)
end

local map = function(lhs, rhs, desc)
  vim.keymap.set("t", lhs, rhs, { desc = desc })
  mapped[lhs] = true
end

local scratch = vim.fn.tempname()
local usage_file = scratch .. "/usage.json"

local echoed_after = function(typed)
  local real, echoed = vim.api.nvim_echo, {}
  vim.api.nvim_echo = function(...)
    echoed[#echoed + 1] = { ... }
  end
  vim.keymap.set("n", "<C-q>l", "<Cmd>let g:keytools_hint = 1<CR>")
  vim.api.nvim_feedkeys(vim.keycode(typed), "xt", false)
  vim.wait(20, function()
    return #echoed > 0
  end)
  vim.api.nvim_echo = real
  vim.keymap.del("n", "<C-q>l")
  return echoed
end

t.describe("keytools jar", function()
  t.after_each(function()
    make_sut().disable()
    vim.fn.delete(scratch, "rf")
    for lhs in pairs(mapped) do
      vim.keymap.del("t", lhs)
    end
    mapped = {}
  end)

  t.it("is on after setup and off after disable", function()
    local keytools = make_sut()

    keytools.setup({})
    local after_setup = keytools.is_enabled()
    keytools.disable()

    t.eq({ true, false }, { after_setup, keytools.is_enabled() })
  end)

  t.it("changes nothing when an option is bad", function()
    local keytools = make_sut()

    local ok = pcall(keytools.setup, { modes = { "q" } })

    t.eq({ false, false }, { ok, keytools.is_enabled() })
  end)

  t.it("reports the number of findings of each check in its modes", function()
    local keytools = make_sut()
    map("<C-q>w", "w", "Word")
    map("<C-q>ww", "ww", "Words")
    map("<C-q>u", "u")
    map("<C-q>v", "v")
    keytools.setup({ modes = { "t" } })

    local lines = health_lines(keytools)

    t.eq({
      "ok keytools is on",
      "ok builtin: no findings",
      "ok replaced: no findings",
      "warn undescribed: 2 findings",
      "warn wait: 1 finding",
    }, lines)
  end)

  t.it("reports only that it is off after disable", function()
    local keytools = make_sut()
    keytools.setup({ modes = { "t" } })
    keytools.disable()

    local lines = health_lines(keytools)

    t.eq({ "ok keytools is set up and off" }, lines)
  end)

  t.it("counts the keys whose mapping changed after setup", function()
    local keytools = make_sut()
    map("<C-q>r", "a", "Replace")
    keytools.setup({ modes = { "t" } })
    map("<C-q>r", "b", "Replace")

    local lines = health_lines(keytools)

    t.eq({
      "ok keytools is on",
      "ok builtin: no findings",
      "warn replaced: 1 finding",
      "ok undescribed: no findings",
      "ok wait: no findings",
    }, lines)
  end)

  t.it("takes a new snapshot when setup runs again", function()
    local keytools = make_sut()
    map("<C-q>r", "a", "Replace")
    keytools.setup({ modes = { "t" } })
    map("<C-q>r", "b", "Replace")
    keytools.setup({ modes = { "t" } })

    local lines = health_lines(keytools)

    t.eq({
      "ok keytools is on",
      "ok builtin: no findings",
      "ok replaced: no findings",
      "ok undescribed: no findings",
      "ok wait: no findings",
    }, lines)
  end)

  t.it("records the mapping sets made after setup when record is on", function()
    local keytools = make_sut()
    keytools.setup({ modes = { "t" }, record = true })

    map("<C-q>s", "s", "Set")

    t.eq({ "t <C-Q>s" }, recorded_keys())
  end)

  t.it("starts the record with the mappings that existed at setup", function()
    local keytools = make_sut()
    map("<C-q>e", "e", "Existing")
    keytools.setup({ modes = { "t" }, record = true })

    map("<C-q>e", "f", "Again")

    t.eq({ "t <C-Q>e", "t <C-Q>e" }, recorded_keys())
  end)

  t.it("stops recording on disable", function()
    local keytools = make_sut()
    local original = vim.api.nvim_set_keymap
    keytools.setup({ record = true })

    keytools.disable()

    t.eq(true, vim.api.nvim_set_keymap == original)
  end)

  t.it("records each set once after setup runs again", function()
    local keytools = make_sut()
    keytools.setup({ modes = { "t" }, record = true })
    keytools.setup({ modes = { "t" }, record = true })

    map("<C-q>s", "s", "Set")

    t.eq({ "t <C-Q>s" }, recorded_keys())
  end)

  t.it("lists every mapping with the plugin that owns it", function()
    local keytools = make_sut()
    local root = vim.fn.getcwd()
    vim.opt.runtimepath:prepend(root)
    map("<C-q>k", "k", "Key")
    keytools.setup({ modes = { "t" } })

    local keys = keytools.keys()
    vim.opt.runtimepath:remove(root)

    local found = vim.tbl_filter(function(record)
      return table.concat(record.keys) == "<C-Q>k"
    end, keys)
    t.eq(
      { vim.fs.basename(root) },
      vim.tbl_map(function(record)
        return record.owner
      end, found)
    )
  end)

  t.it("lists the findings of every check for a buffer, Neovim's own keys included", function()
    local keytools = make_sut()
    local buffer = vim.api.nvim_create_buf(false, true)
    vim.keymap.set("n", "ZQ", "<Nop>", { buffer = buffer })
    keytools.setup({ modes = { "n" } })

    local findings = keytools.findings(buffer)
    vim.api.nvim_buf_delete(buffer, { force = true })

    t.eq(
      { "builtin n ZQ", "undescribed n ZQ" },
      vim.tbl_map(
        function(finding)
          return ("%s %s %s"):format(finding.check, finding.mode, finding.keys)
        end,
        vim.tbl_filter(function(finding)
          return finding.keys == "ZQ"
        end, findings)
      )
    )
  end)

  t.it("lists clashes among the findings while it records", function()
    local keytools = make_sut()
    keytools.setup({ modes = { "t" }, record = true })
    map("<C-q>c", "a", "Clash")
    vim.keymap.set("t", "<C-q>c", "b", { desc = "Clash" })

    local findings = keytools.findings()

    t.eq(
      { "<C-Q>c" },
      vim.tbl_map(
        function(finding)
          return finding.keys
        end,
        vim.tbl_filter(function(finding)
          return finding.check == "clash"
        end, findings)
      )
    )
  end)

  t.it("counts the clashes in the health report while it records", function()
    local keytools = make_sut()
    keytools.setup({ modes = { "t" }, record = true })
    map("<C-q>c", "a", "Clash")
    vim.keymap.set("t", "<C-q>c", "b", { desc = "Clash" })

    local lines = health_lines(keytools)

    t.eq({
      "ok keytools is on",
      "ok builtin: no findings",
      "warn clash: 1 finding",
      "ok replaced: no findings",
      "ok undescribed: no findings",
      "ok wait: no findings",
    }, lines)
  end)

  t.it("lists the letters and digits still free under a written prefix", function()
    local keytools = make_sut()
    map("<Space>a", "a", "A")
    map("<Space>b", "b", "B")
    keytools.setup({ modes = { "t" } })

    local free = keytools.free("t", "<Space>")

    t.eq({ "c", "9", 60 }, { free[1], free[#free], #free })
  end)

  t.it("returns from the lint with zero when no finding fails it", function()
    local keytools = make_sut()
    map("<C-q>u", "u")
    keytools.setup({ modes = { "t" }, lint = { "wait" } })

    local count = keytools.lint()

    t.eq(0, count)
  end)

  t.it("reads the keys after a prefix and runs the mapping they name when the menu is on", function()
    local keytools = make_sut()
    local ran = false
    vim.keymap.set("n", "<C-q>a", function()
      ran = true
    end)
    keytools.setup({ menu = true, pause = 0, usage = { file = usage_file } })
    vim.api.nvim_exec_autocmds("SafeState", {})

    press_prefix("<C-q>", "a")
    vim.keymap.del("n", "<C-q>a")

    t.eq({ true, "keytools prefix" }, { ran, vim.fn.maparg("<C-q>", "n", false, true).desc })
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

  t.it("sets no prefix mapping on an excluded key", function()
    local keytools = make_sut()

    keytools.setup({ menu = true, exclude = { "z" } })
    vim.api.nvim_exec_autocmds("SafeState", {})

    t.eq({ "", "keytools prefix" }, { vim.fn.maparg("z", "n"), vim.fn.maparg("g", "n", false, true).desc })
  end)

  t.it("makes a key a prefix one tick after a mapping that starts with it is added", function()
    local keytools = make_sut()
    keytools.setup({ menu = true })
    vim.api.nvim_exec_autocmds("SafeState", {})

    vim.keymap.set("n", "Qx", "x")
    vim.api.nvim_exec_autocmds("User", { pattern = "LatePlugin" })
    vim.wait(20, function()
      return false
    end)
    local desc = vim.fn.maparg("Q", "n", false, true).desc
    vim.keymap.del("n", "Qx")

    t.eq("keytools prefix", desc)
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

  t.it("follows a mapping added after a prefix was read once mappings may have changed", function()
    local keytools = make_sut()
    local ran = {}
    vim.keymap.set("n", "<C-q>a", function()
      ran[#ran + 1] = "a"
    end)
    keytools.setup({ menu = true, pause = 0, usage = { file = usage_file } })
    vim.api.nvim_exec_autocmds("SafeState", {})
    press_prefix("<C-q>", "a")

    vim.keymap.set("n", "<C-q>b", function()
      ran[#ran + 1] = "b"
    end)
    vim.api.nvim_exec_autocmds("CmdlineLeave", {})
    vim.wait(20, function()
      return false
    end)
    press_prefix("<C-q>", "b")
    vim.keymap.del("n", "<C-q>a")
    vim.keymap.del("n", "<C-q>b")

    t.eq({ "a", "b" }, ran)
  end)

  t.it("writes the uses of the mappings the menu ran to the usage file when it is disabled", function()
    local keytools = make_sut()
    vim.keymap.set("n", "<C-q>a", function() end)
    keytools.setup({ menu = true, pause = 0, usage = { file = usage_file } })
    vim.api.nvim_exec_autocmds("SafeState", {})
    press_prefix("<C-q>", "a")
    press_prefix("<C-q>", "a")
    vim.keymap.del("n", "<C-q>a")

    keytools.disable()

    t.eq({ ["n <C-Q>a"] = { [os.date("%Y-%m-%d")] = 2 } }, require("pantry.keytools.adapters.store").read(usage_file))
  end)

  t.it("writes the uses of the mappings the menu ran when Neovim exits", function()
    local keytools = make_sut()
    vim.keymap.set("n", "<C-q>a", function() end)
    keytools.setup({ menu = true, pause = 0, usage = { file = usage_file } })
    vim.api.nvim_exec_autocmds("SafeState", {})
    press_prefix("<C-q>", "a")
    vim.keymap.del("n", "<C-q>a")

    vim.api.nvim_exec_autocmds("VimLeavePre", { group = "pantry.keytools.exit" })

    t.eq({ ["n <C-Q>a"] = { [os.date("%Y-%m-%d")] = 1 } }, require("pantry.keytools.adapters.store").read(usage_file))
  end)

  t.it("raises nothing at exit or on disable when the usage file cannot be written", function()
    local keytools = make_sut()
    vim.fn.mkdir(scratch, "p")
    vim.fn.writefile({}, scratch .. "/plain")
    vim.keymap.set("n", "<C-q>a", function() end)
    keytools.setup({ menu = true, pause = 0, usage = { file = scratch .. "/plain/usage.json" } })
    vim.api.nvim_exec_autocmds("SafeState", {})
    press_prefix("<C-q>", "a")
    vim.keymap.del("n", "<C-q>a")

    local at_exit = pcall(vim.api.nvim_exec_autocmds, "VimLeavePre", { group = "pantry.keytools.exit" })

    t.eq({ true, true }, { at_exit, (pcall(keytools.disable)) })
  end)

  t.it("lists every mapping with its group and uses", function()
    local keytools = make_sut()
    local today = os.date("%Y-%m-%d")
    require("pantry.keytools.adapters.store").write(usage_file, { ["t <C-Q>u"] = { [today] = 6 } }, today, 30)
    map("<C-q>u", "u", "Used")
    map("<C-q>n", "n", "Never")
    keytools.setup({ modes = { "t" }, usage = { file = usage_file } })

    local found = vim.tbl_filter(function(key)
      return vim.startswith(key.keys, "<C-Q>")
    end, keytools.usage(0))

    t.eq({
      { mode = "t", keys = "<C-Q>n", desc = "Never", group = "never", uses = 0 },
      { mode = "t", keys = "<C-Q>u", desc = "Used", group = "most", uses = 6 },
    }, found)
  end)

  t.it("lists what the typed keys ran, newest first", function()
    local keytools = make_sut()
    vim.keymap.set("n", "<C-q>h", function() end, { desc = "History" })
    keytools.setup({})

    vim.api.nvim_feedkeys(vim.keycode("<C-q>hj"), "xt", false)

    local entries = keytools.history()
    vim.keymap.del("n", "<C-q>h")
    t.eq(
      { { "j", true }, { "<C-Q>h", true, "History" } },
      { { entries[1].keys, entries[1].matched }, { entries[2].keys, entries[2].matched, entries[2].desc } }
    )
  end)

  t.it("stops keeping typed keys when it is disabled", function()
    local keytools = make_sut()
    keytools.setup({})
    vim.api.nvim_feedkeys("j", "xt", false)

    keytools.disable()
    vim.api.nvim_feedkeys("k", "xt", false)

    t.eq(
      { "j" },
      vim.tbl_map(function(entry)
        return entry.keys
      end, keytools.history())
    )
  end)

  t.it("names the mapping that runs a command, preferring one in the current file", function()
    local keytools = make_sut()
    vim.keymap.set("n", "<C-q>e", "<Cmd>echo 'hint'<CR>", { desc = "Echo" })
    vim.keymap.set("n", "<C-q>f", "<Cmd>echo 'hint'<CR>", { buffer = 0 })
    keytools.setup({})

    local hint = keytools.hint("echo 'hint'")
    vim.keymap.del("n", "<C-q>e")
    vim.keymap.del("n", "<C-q>f", { buffer = 0 })

    t.eq({ mode = "n", keys = "<C-Q>f" }, hint)
  end)

  t.it("shows one dim line, kept out of the message history, after a typed command a mapping runs", function()
    local keytools = make_sut()
    keytools.setup({})

    local echoed = echoed_after(":let g:keytools_hint = 1<CR>")

    t.eq({ { { { "keytools: <C-Q>l does this", "Comment" } }, false, {} } }, echoed)
  end)

  t.it("shows no hint line when hints are off", function()
    local keytools = make_sut()
    keytools.setup({ hints = false })

    local echoed = echoed_after(":let g:keytools_hint = 1<CR>")

    t.eq({}, echoed)
  end)

  t.it("shows no hint line when the command line was cancelled", function()
    local keytools = make_sut()
    keytools.setup({})

    local echoed = echoed_after(":let g:keytools_hint = 1<C-c>")

    t.eq({}, echoed)
  end)
end)
