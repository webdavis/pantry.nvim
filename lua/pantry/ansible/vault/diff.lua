local layout = require("pantry.ansible.vault.core.diff")
local scratch = require("pantry.ansible.vault.scratch")
local text = require("pantry.ansible.vault.core.text")
local words = require("pantry.ansible.vault.present.notices")

local M = {}

M.new = function(deps)
  local diff = {}
  local panes = {}

  local say_nothing = function()
    deps.notify(words.nothing_in_diff())
  end

  local scratch = function(name, lines)
    local buf = scratch.new(function()
      deps.notify(words.diff_not_written())
    end)
    panes[buf] = true
    vim.b[buf].pantry_ansible_vault = true
    vim.api.nvim_buf_set_name(buf, name)
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    vim.bo[buf].modified = false
    vim.bo[buf].modifiable = false
    vim.bo[buf].filetype = "yaml"
    vim.api.nvim_create_autocmd("BufWipeout", {
      buffer = buf,
      callback = function()
        panes[buf] = nil
      end,
    })
    vim.keymap.set("n", "q", vim.cmd.tabclose, { buffer = buf, desc = "ansible: close the vault diff" })
    vim.keymap.set("n", "gf", say_nothing, { buffer = buf, desc = "ansible: nothing to follow in a vault diff" })
    vim.keymap.set({ "n", "x" }, "gx", say_nothing, { buffer = buf, desc = "ansible: nothing to open in a vault diff" })
    vim.keymap.set({ "n", "x" }, "K", say_nothing, { buffer = buf, desc = "ansible: nothing to show in a vault diff" })
    return buf
  end

  local committed = function(root, path)
    local name = vim.fs.basename(path)
    local shown = deps.system({ "git", "-C", vim.fs.dirname(path), "show", "HEAD:./" .. name }, {})
    if shown.code ~= 0 then
      return nil, words.not_committed(name)
    end
    local label = text.label(shown.stdout:match("^[^\n]*"))
    if not label then
      return (text.split(shown.stdout))
    end
    local plain, problem = deps.lock.open(root, label, shown.stdout)
    if not plain then
      return nil, words.not_opened("the committed " .. name, problem)
    end
    return (text.split(plain))
  end

  diff.show = function(buf)
    local path = vim.api.nvim_buf_get_name(buf)
    if not deps.vault(buf) then
      deps.notify(words.no_vault_here())
      return
    end
    if not layout.internal(vim.o.diffopt, vim.o.diffexpr) then
      deps.notify(words.external_diff())
      return
    end
    local root = deps.root(buf)
    if not deps.allow(root) then
      deps.notify(words.not_opened("the committed " .. vim.fs.basename(path), { untrusted = true }))
      return
    end
    local before, problem = committed(root, path)
    if not before then
      deps.notify(problem)
      return
    end
    local relative = vim.fs.relpath(root, path) or vim.fs.basename(path)
    local names, labels = layout.names(relative), layout.labels(relative)
    local left = scratch(names[1], before)
    local right = scratch(names[2], vim.api.nvim_buf_get_lines(buf, 0, -1, false))
    vim.cmd("tab sbuffer " .. left)
    local wins = { vim.api.nvim_get_current_win() }
    vim.cmd({
      cmd = "sbuffer",
      args = { tostring(right) },
      mods = { split = "belowright", vertical = layout.split(vim.o.columns) == "vertical" },
    })
    wins[2] = vim.api.nvim_get_current_win()
    for index, win in ipairs(wins) do
      vim.wo[win].winbar = labels[index]:gsub("%%", "%%%%")
      vim.api.nvim_win_call(win, vim.cmd.diffthis)
    end
  end

  diff.close_all = function()
    for buf in pairs(panes) do
      vim.api.nvim_buf_delete(buf, { force = true })
    end
  end

  return diff
end

return M
