local text = require("pantry.ansible.vault.core.text")
local words = require("pantry.ansible.vault.present.notices")

local M = {}

M.new = function(deps)
  local files = {}
  local open, excluded = {}, {}
  local group

  local name_of = function(path)
    return vim.fs.basename(path)
  end

  local whole_text = function(buf)
    local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
    return text.join(lines, vim.bo[buf].eol or vim.bo[buf].fixeol)
  end

  local written_text = function(event)
    if event.event == "BufWriteCmd" then
      return whole_text(event.buf)
    end
    local first = vim.api.nvim_buf_get_mark(event.buf, "[")[1]
    local last = vim.api.nvim_buf_get_mark(event.buf, "]")[1]
    return text.join(vim.api.nvim_buf_get_lines(event.buf, first - 1, last, false), true)
  end

  local write = function(event)
    local vault = open[event.buf]
    local target = vim.fn.fnamemodify(event.match, ":p")
    local plain = written_text(event)
    local own = event.event == "BufWriteCmd"
      and vim.fn.resolve(target) == vim.fn.resolve(vim.api.nvim_buf_get_name(event.buf))
    if own and vault.hash == deps.hash(plain) and vim.uv.fs_stat(target) then
      vim.bo[event.buf].modified = false
      return
    end
    local cipher, problem = deps.lock.seal(vault.root, vault.label, vault.source, plain)
    local saved = cipher ~= nil
    if saved then
      saved, problem = deps.replace(target, cipher)
      problem = problem and { reason = problem }
    end
    if not saved then
      deps.notify(words.not_saved(name_of(target), problem))
      return
    end
    if own then
      vault.hash = deps.hash(plain)
      vim.bo[event.buf].modified = false
    end
  end

  local forget_in_shada = function(path)
    local entry = "r" .. path:match("^[^,]*")
    if vim.o.shada ~= "" and not excluded[entry] then
      excluded[entry] = true
      vim.opt.shada:append(entry)
    end
  end

  -- Visual K and gx hand the selected or found text to another program.
  local REFUSED = { { "x", "K", "visual K" }, { "n", "gx", "gx" }, { "x", "gx", "gx" } }

  local refuse_keys = function(buf)
    for _, key in ipairs(REFUSED) do
      vim.keymap.set(key[1], key[2], function()
        deps.notify(words.handed_nowhere(key[3]))
      end, { buffer = buf, desc = "ansible: " .. key[3] .. " hands no decrypted text to another program" })
    end
  end

  local allow_keys = function(buf)
    for _, key in ipairs(REFUSED) do
      pcall(vim.keymap.del, key[1], key[2], { buffer = buf })
    end
  end

  local forget = function(buf)
    vim.api.nvim_clear_autocmds({ group = group, buffer = buf })
    vim.b[buf].pantry_ansible_vault = nil
    allow_keys(buf)
    open[buf] = nil
  end

  local guard = function(buf)
    vim.api.nvim_clear_autocmds({ group = group, buffer = buf })
    vim.bo[buf].swapfile = false
    forget_in_shada(vim.api.nvim_buf_get_name(buf))
    vim.b[buf].pantry_ansible_vault = true
    refuse_keys(buf)
    vim.api.nvim_create_autocmd({ "BufWriteCmd", "FileWriteCmd" }, { group = group, buffer = buf, callback = write })
    vim.api.nvim_create_autocmd("FileAppendCmd", {
      group = group,
      buffer = buf,
      callback = function()
        deps.notify(words.no_append())
      end,
    })
    vim.api.nvim_create_autocmd("BufUnload", {
      group = group,
      buffer = buf,
      callback = function()
        forget(buf)
      end,
    })
  end

  local show = function(buf, plain)
    local lines, eol = text.split(plain)
    local levels = vim.bo[buf].undolevels
    vim.bo[buf].undolevels = -1
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    -- U keeps the last line changed alone until another line is changed alone, so two lines are changed alone.
    for row = 0, math.min(1, #lines - 1) do
      vim.api.nvim_buf_set_lines(buf, row, row + 1, false, { lines[row + 1] })
    end
    vim.bo[buf].undolevels = levels
    vim.bo[buf].eol = eol
    vim.bo[buf].modified = false
  end

  local decrypt = function(buf)
    local path = vim.api.nvim_buf_get_name(buf)
    local label = text.label(vim.api.nvim_buf_get_lines(buf, 0, 1, false)[1] or "")
    local root = label and vim.bo[buf].buftype == "" and deps.project(path)
    if not root then
      return
    end
    local plain, source = deps.lock.open(root, label, whole_text(buf))
    if not plain then
      deps.notify(words.not_opened(name_of(path), source))
      return
    end
    guard(buf)
    show(buf, plain)
    open[buf] = { root = root, label = label, source = source, hash = deps.hash(plain) }
  end

  local close = function(buf)
    local path = vim.api.nvim_buf_get_name(buf)
    local lines = vim.fn.filereadable(path) == 1 and vim.fn.readfile(path) or {}
    show(buf, text.join(lines, true))
    vim.b[buf].pantry_ansible_vault = nil
    allow_keys(buf)
    vim.bo[buf].swapfile = vim.go.swapfile
  end

  files.lines = function(path)
    for buf in pairs(open) do
      if vim.api.nvim_buf_is_loaded(buf) and vim.fn.resolve(vim.api.nvim_buf_get_name(buf)) == vim.fn.resolve(path) then
        return vim.api.nvim_buf_get_lines(buf, 0, -1, false)
      end
    end
  end

  files.start = function(next_group)
    group = next_group
    vim.api.nvim_create_autocmd("BufReadPost", {
      group = group,
      callback = function(event)
        decrypt(event.buf)
      end,
    })
    for buf in pairs(open) do
      guard(buf)
    end
  end

  files.stop = function(carry)
    if carry then
      return {}
    end
    local dropped = {}
    for buf in pairs(open) do
      if vim.api.nvim_buf_is_loaded(buf) then
        if vim.bo[buf].modified then
          dropped[#dropped + 1] = name_of(vim.api.nvim_buf_get_name(buf))
        end
        close(buf)
      end
    end
    for entry in pairs(excluded) do
      vim.opt.shada:remove(entry)
    end
    open, excluded = {}, {}
    table.sort(dropped)
    return dropped
  end

  return files
end

return M
