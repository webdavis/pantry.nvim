local Lsp = require("pantry.sticky-context.read.lsp")
local Unlocked = require("pantry.sticky-context.read.unlocked")
local treesitter = require("pantry.treesitter")

local M = {}

local function buffer_document(buf, file, root, kind_of, language)
  return {
    buf = buf,
    tick = vim.api.nvim_buf_get_changedtick(buf),
    file = file,
    source = buf,
    root = root,
    filetype = vim.bo[buf].filetype,
    language = language,
    kind_of = kind_of,
    line = function(row)
      if vim.api.nvim_buf_is_loaded(buf) then
        return vim.api.nvim_buf_get_lines(buf, row, row + 1, false)[1] or ""
      end
      return ""
    end,
  }
end

local function read_file(file, done)
  local cancelled = false
  local function reply(text)
    vim.schedule(function()
      if not cancelled then
        done(text)
      end
    end)
  end
  vim.uv.fs_open(file, "r", 0, function(err, fd)
    if err then
      return reply(nil)
    end
    local function finish(text)
      vim.uv.fs_close(fd, function()
        reply(text)
      end)
    end
    if cancelled then
      return finish(nil)
    end
    vim.uv.fs_fstat(fd, function(stat_err, stat)
      if cancelled or stat_err or stat.type ~= "file" or stat.size == 0 then
        return finish(nil)
      end
      vim.uv.fs_read(fd, stat.size, 0, function(read_err, text)
        finish(not read_err and text or nil)
      end)
    end)
  end)
  return function()
    cancelled = true
  end
end

M.new = function(deps)
  local blocks = deps.blocks
  local function search(doc, word, done)
    local root = deps.project_root(doc.file)
    if not root then
      return done(nil)
    end
    return deps.run(
      { "rg", "--files-with-matches", "--null", "--fixed-strings", "--word-regexp", "--", word, root },
      { timeout = 2000 },
      function(result)
        done((result.code == 0 or result.code == 1) and vim.split(result.stdout, "\0", { trimempty = true }) or nil)
      end
    )
  end
  local function loaded_files(doc)
    local found = {}
    local root = deps.project_root(doc.file)
    if root then
      for _, buf in ipairs(vim.api.nvim_list_bufs()) do
        if vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].modified and vim.bo[buf].buftype == "" then
          local file = vim.api.nvim_buf_get_name(buf)
          if file ~= "" and vim.fs.relpath(root, file) then
            found[#found + 1] = file
          end
        end
      end
    end
    return found
  end

  local function project_files(root, paths, done)
    local command = { "git", "--literal-pathspecs", "-C", root, "ls-files", "-z", "--cached", "--" }
    for path in pairs(paths) do
      command[#command + 1] = path
    end
    return deps.run(command, { timeout = 2000 }, function(result)
      local tracked = {}
      if result.code == 0 then
        for path in vim.gsplit(result.stdout, "\0", { trimempty = true }) do
          tracked[path] = true
        end
      end
      done(tracked)
    end)
  end
  local temporary = {}
  local unlocked = Unlocked.new(deps.defer)
  local function in_use(buf, entry)
    return #vim.fn.win_findbuf(buf) > 0 or vim.bo[buf].modified or entry.created and vim.bo[buf].buflisted
  end
  local function close_unused(buf)
    local entry = temporary[buf]
    if not entry or entry.users > 0 then
      return
    end
    if entry.created and vim.api.nvim_buf_is_valid(buf) and not in_use(buf, entry) then
      vim.api.nvim_buf_delete(buf, {})
    end
    temporary[buf] = nil
  end
  local function attach_file(client, doc)
    local existing = doc.buf or vim.fn.bufnr(doc.file)
    if existing ~= -1 and client.attached_buffers[existing] and not temporary[existing] then
      return nil, existing
    end
    local buf = existing ~= -1 and existing or vim.fn.bufadd(doc.file)
    local entry = temporary[buf] or { created = existing == -1, users = 0, clients = {} }
    temporary[buf] = entry
    if not vim.api.nvim_buf_is_loaded(buf) then
      vim.fn.bufload(buf)
    end
    local held = entry.clients[client.id]
    if not held then
      held = { users = 0 }
      entry.clients[client.id] = held
      held.owned = not client.attached_buffers[buf] and vim.lsp.buf_attach_client(buf, client.id)
    end
    held.users = held.users + 1
    entry.users = entry.users + 1
    local function release()
      held.users = held.users - 1
      entry.users = entry.users - 1
      if held.users == 0 then
        if
          held.owned
          and vim.api.nvim_buf_is_valid(buf)
          and not in_use(buf, entry)
          and client.attached_buffers[buf]
        then
          vim.lsp.buf_detach_client(buf, client.id)
        end
        entry.clients[client.id] = nil
      end
      if entry.users == 0 then
        unlocked.run(buf, close_unused)
      end
    end
    return release, buf
  end
  local function document(file, done)
    local buf = vim.fn.bufnr(file)
    if buf ~= -1 and vim.api.nvim_buf_is_loaded(buf) then
      local root, kind_of, language = blocks.tree(buf)
      return done(root and buffer_document(buf, file, root, kind_of, language))
    end
    local filetype = vim.filetype.match({ filename = file })
    local language = filetype and treesitter.language(filetype)
    if not language or not vim.treesitter.language.add(language) then
      return done(nil)
    end
    return read_file(file, function(text)
      if not text then
        return done(nil)
      end
      local root, kind_of = blocks.parse(text, language)
      if not root then
        return done(nil)
      end
      local lines = vim.split(text, "\n", { plain = true })
      done({
        file = file,
        source = text,
        root = root,
        language = language,
        filetype = filetype,
        kind_of = kind_of,
        line = function(row)
          return lines[row + 1] or ""
        end,
      })
    end)
  end
  local read = Lsp.new({
    clients = function(buf)
      return vim.lsp.get_clients({ bufnr = buf })
    end,
    text_of = vim.treesitter.get_node_text,
    uri_of = vim.fn.has("nvim-0.13") == 1 and vim.uri.from_fname or vim.uri_from_fname,
    path_of = vim.fn.has("nvim-0.13") == 1 and vim.uri.to_fname or vim.uri_to_fname,
    attach_file = attach_file,
    document = document,
    loaded_files = loaded_files,
    search = search,
    project_root = deps.project_root,
    project_files = project_files,
    byte_index = vim.str_byteindex,
    utf_index = vim.str_utfindex,
  })
  local function read_subject(request, done)
    local buf = request.buf
    if not vim.api.nvim_buf_is_loaded(buf) or vim.api.nvim_buf_get_changedtick(buf) ~= request.tick then
      return done(nil)
    end
    local file = vim.api.nvim_buf_get_name(buf)
    if file == "" and request.language ~= "bash" then
      return done(nil)
    end
    local doc = buffer_document(buf, file, request.root, request.kind_of, request.language)
    return read(doc, request.node, done)
  end
  return {
    read = read_subject,
    temporary = function(buf)
      return temporary[buf] ~= nil
    end,
  }
end

return M
