local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools.adapters.prefix")
end

local entered = function()
  local buffer = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_set_current_buf(buffer)
  return buffer
end

local first_for = function(buffer, mode, key)
  for _, mapping in ipairs(vim.api.nvim_buf_get_keymap(buffer, mode)) do
    if vim.startswith(mapping.lhs, key) then
      return { keys = mapping.lhs, nowait = mapping.nowait, desc = mapping.desc }
    end
  end
end

t.describe("keytools prefix adapter", function()
  local buffer

  t.after_each(function()
    make_sut().disable()
    vim.api.nvim_buf_delete(buffer, { force = true })
    vim.api.nvim_exec_autocmds("SafeState", { group = "matchparen" })
  end)

  t.it("sets a file-local nowait mapping for each prefix key on entering a file, which hands the key over", function()
    local prefix = make_sut()
    local pressed = {}
    prefix.enable({ { mode = "n", key = "<C-Q>" } }, function(mode, key)
      pressed[#pressed + 1] = mode .. " " .. key
    end)
    buffer = entered()

    vim.api.nvim_feedkeys(vim.keycode("<C-q>"), "mx", false)

    t.eq({ keys = "<C-Q>", nowait = 1, desc = prefix.desc }, first_for(buffer, "n", "<C-Q>"))
    t.eq({ "n <C-Q>" }, pressed)
  end)

  t.it("keeps its mapping the newest file-local mapping for its key when Neovim is idle", function()
    local prefix = make_sut()
    prefix.enable({ { mode = "n", key = "<C-Q>" } }, function() end)
    buffer = entered()
    vim.keymap.set("n", "<C-q>d", "x", { buffer = buffer })

    vim.api.nvim_exec_autocmds("SafeState", {})

    t.eq({ keys = "<C-Q>", nowait = 1, desc = prefix.desc }, first_for(buffer, "n", "<C-Q>"))
    t.eq("x", vim.fn.maparg("<C-q>d", "n"))
  end)

  t.it("leaves a file-local mapping that the user set on the prefix key itself", function()
    local prefix = make_sut()
    prefix.enable({ { mode = "n", key = "<C-Q>" } }, function() end)
    buffer = vim.api.nvim_create_buf(false, true)
    vim.keymap.set("n", "<C-q>", "x", { buffer = buffer })

    vim.api.nvim_set_current_buf(buffer)
    prefix.disable()

    t.eq("x", vim.fn.maparg("<C-q>", "n"))
  end)

  t.it("takes the lead again after a language server sets file-local mappings on attach", function()
    local prefix = make_sut()
    prefix.enable({ { mode = "n", key = "<C-Q>" } }, function() end)
    buffer = entered()
    local server = vim.api.nvim_create_autocmd("LspAttach", {
      callback = function(event)
        vim.keymap.set("n", "<C-q>d", "x", { buffer = event.buf })
      end,
    })

    vim.api.nvim_exec_autocmds("LspAttach", { buffer = buffer, data = { client_id = 1 } })
    vim.wait(20, function()
      return false
    end)
    vim.api.nvim_del_autocmd(server)

    t.eq({ keys = "<C-Q>", nowait = 1, desc = prefix.desc }, first_for(buffer, "n", "<C-Q>"))
  end)

  t.it("removes its mappings and autocommands on disable", function()
    local prefix = make_sut()
    prefix.enable({ { mode = "x", key = "<C-Q>" } }, function() end)
    buffer = entered()

    prefix.disable()
    vim.api.nvim_exec_autocmds("SafeState", {})

    t.eq({}, vim.api.nvim_buf_get_keymap(buffer, "x"))
    t.eq(false, (pcall(vim.api.nvim_get_autocmds, { group = "pantry.keytools.prefix" })))
  end)

  t.it("sets new prefix keys on every loaded file and removes the keys no longer given", function()
    local prefix = make_sut()
    prefix.enable({ { mode = "n", key = "<C-Q>" } }, function() end)
    buffer = entered()
    local other = entered()

    prefix.update({ { mode = "n", key = "<C-G>" } })

    local found = vim.tbl_map(function(file)
      return { first_for(file, "n", "<C-Q>"), (first_for(file, "n", "<C-G>") or {}).desc }
    end, { buffer, other })
    vim.api.nvim_buf_delete(other, { force = true })
    t.eq({ { nil, prefix.desc }, { nil, prefix.desc } }, found)
  end)
end)
