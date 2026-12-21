local save = require("pantry.ansible.vault.core.save")
local text = require("pantry.ansible.vault.core.text")
local words = require("pantry.ansible.vault.present.notices")

local M = {}

M.new = function(deps)
  local files = {}
  local open, excluded, reading = {}, {}, {}
  local group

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

  local stamp = function(path)
    local stat = vim.uv.fs_stat(path)
    return stat and ("%d.%d:%d"):format(stat.mtime.sec, stat.mtime.nsec, stat.size)
  end

  local write = function(event)
    local vault = open[event.buf]
    local target = vim.fn.fnamemodify(event.match, ":p")
    local plain = written_text(event)
    local own = event.event == "BufWriteCmd"
      and vim.fn.resolve(target) == vim.fn.resolve(vim.api.nvim_buf_get_name(event.buf))
    local decided = save.decide({
      own_file = own,
      read_file = vim.fn.resolve(target) == vault.file,
      same_text = vault.hash == deps.hash(plain),
      same_stamp = stamp(target) == vault.stamp,
      bang = vim.v.cmdbang == 1,
    })
    if decided == "skip" then
      vim.bo[event.buf].modified = false
      return
    elseif decided == "changed" then
      local said = stamp(target) == vault.partial and words.holds_part or words.changed_on_disk
      deps.notify(said(vim.fs.basename(target)))
      return
    end
    local saved, problem = files.seal_into(target, vault, plain)
    if not saved then
      deps.notify(words.not_saved(vim.fs.basename(target), problem))
      return
    end
    if own then
      vault.hash = deps.hash(plain)
      vault.file, vault.stamp = vim.fn.resolve(target), stamp(target)
      vim.bo[event.buf].modified = false
    elseif vim.fn.resolve(target) == vault.file then
      vault.partial = stamp(target)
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

  -- A plain buffer again takes the file's time as read, so :checktime reloads nothing the jar wrote itself.
  local settle = function(buf)
    local id = vim.api.nvim_create_autocmd("FileChangedShell", {
      buffer = buf,
      callback = function()
        vim.v.fcs_choice = ""
      end,
    })
    local own = vim.fn.getbufvar(buf, "&l:autoread")
    vim.api.nvim_buf_call(buf, function()
      -- 'autoread' reloads without asking FileChangedShell.
      vim.cmd("setlocal noautoread")
      vim.cmd.checktime(buf)
      vim.cmd(own == -1 and "set autoread<" or ("setlocal %sautoread"):format(own == 1 and "" or "no"))
    end)
    vim.api.nvim_del_autocmd(id)
  end

  local forget = function(buf)
    vim.api.nvim_clear_autocmds({ group = group, buffer = buf })
    vim.b[buf].pantry_ansible_vault = nil
    vim.bo[buf].buftype = ""
    allow_keys(buf)
    open[buf] = nil
  end

  local guard = function(buf)
    vim.api.nvim_clear_autocmds({ group = group, buffer = buf })
    -- Language servers that start for a file type skip a buffer whose 'buftype' is set.
    vim.bo[buf].buftype = "acwrite"
    vim.bo[buf].swapfile = false
    vim.bo[buf].undofile = false
    for _, client in ipairs(vim.lsp.get_clients({ bufnr = buf })) do
      vim.lsp.buf_detach_client(buf, client.id)
    end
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

  local prepare = function(buf)
    local path = vim.api.nvim_buf_get_name(buf)
    if vim.bo[buf].buftype == "" and deps.encrypted(path) and deps.project(path) then
      reading[buf] = true
      vim.bo[buf].buftype = "acwrite"
      vim.bo[buf].swapfile = false
    end
  end

  local decrypt = function(buf)
    if not reading[buf] then
      return
    end
    reading[buf] = nil
    local path = vim.api.nvim_buf_get_name(buf)
    local root = deps.project(path)
    local label = text.label(vim.api.nvim_buf_get_lines(buf, 0, 1, false)[1] or "") or "default"
    local plain, source = deps.lock.open(root, label, whole_text(buf), true)
    if not plain then
      files.release(buf)
      if source.untrusted then
        deps.notify(words.untrusted_file(vim.fs.basename(path)))
      elseif not source.untrusted then
        deps.notify(words.not_opened(vim.fs.basename(path), source))
      end
      return
    end
    show(buf, plain)
    files.adopt(buf, { root = root, label = label, source = source }, plain)
    if not deps.lock.sealable(root, label, source) then
      vim.bo[buf].readonly = true
      deps.notify(words.read_only(vim.fs.basename(path), label))
    end
  end

  local close = function(buf)
    local path = vim.api.nvim_buf_get_name(buf)
    local lines = vim.fn.filereadable(path) == 1 and vim.fn.readfile(path) or {}
    show(buf, text.join(lines, true))
    vim.b[buf].pantry_ansible_vault = nil
    vim.bo[buf].buftype = ""
    allow_keys(buf)
    vim.bo[buf].swapfile = vim.go.swapfile
    vim.bo[buf].undofile = vim.go.undofile
    settle(buf)
  end

  files.adopt = function(buf, vault, plain)
    local path = vim.fn.resolve(vim.api.nvim_buf_get_name(buf))
    guard(buf)
    open[buf] = vim.tbl_extend("force", vault, { hash = deps.hash(plain), file = path, stamp = stamp(path) })
  end

  files.release = function(buf)
    forget(buf)
    vim.bo[buf].swapfile = vim.go.swapfile
    vim.bo[buf].undofile = vim.go.undofile
    settle(buf)
  end

  files.whole_text = whole_text

  files.seal_into = function(path, vault, plain)
    local cipher, problem = deps.lock.seal(vault.root, vault.label, vault.source, plain)
    if not cipher then
      return false, problem
    end
    local saved, failed = deps.replace(path, cipher)
    return saved == true, failed and { reason = failed }
  end

  files.changed = function(buf)
    local vault = open[buf]
    return vault ~= nil and stamp(vault.file) ~= vault.stamp
  end

  files.vault = function(buf)
    return open[buf]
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
    vim.api.nvim_create_autocmd("BufReadPre", {
      group = group,
      callback = function(event)
        prepare(event.buf)
      end,
    })
    vim.api.nvim_create_autocmd("BufReadPost", {
      group = group,
      callback = function(event)
        decrypt(event.buf)
      end,
    })
    -- A session names a buffer whose 'buftype' is set without reading its file, so the vault is read here.
    vim.api.nvim_create_autocmd("SessionLoadPost", {
      group = group,
      nested = true,
      callback = function()
        for _, buf in ipairs(vim.api.nvim_list_bufs()) do
          local path = vim.api.nvim_buf_get_name(buf)
          local unread = vim.api.nvim_buf_is_loaded(buf)
            and not open[buf]
            and not vim.bo[buf].modified
            and vim.deep_equal(vim.api.nvim_buf_get_lines(buf, 0, -1, false), { "" })
          if unread and deps.encrypted(path) and deps.project(path) then
            vim.api.nvim_buf_call(buf, vim.cmd.edit)
          end
        end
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
          dropped[#dropped + 1] = vim.fs.basename(vim.api.nvim_buf_get_name(buf))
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
