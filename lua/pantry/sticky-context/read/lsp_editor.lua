local Lsp = require("pantry.sticky-context.read.lsp")

local M = {}

local function buffer_document(buf, file, root, kind_of, language)
  return {
    buf = buf,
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
  local opened = setmetatable({}, { __mode = "k" })
  local function attach_file(client, doc, uri)
    if doc.buf and client.attached_buffers[doc.buf] then
      return nil
    end
    local files = opened[client] or {}
    opened[client] = files
    if not files[uri] then
      local text = doc.buf and table.concat(vim.api.nvim_buf_get_lines(doc.buf, 0, -1, false), "\n") or doc.source
      local language = client.config.get_language_id
      local opened_ok = client:notify("textDocument/didOpen", {
        textDocument = {
          uri = uri,
          languageId = language and language(doc.buf or 0, doc.filetype) or doc.filetype,
          version = 0,
          text = text,
        },
      })
      if not opened_ok then
        return nil
      end
    end
    files[uri] = (files[uri] or 0) + 1
    return function()
      local users = files[uri] - 1
      files[uri] = users > 0 and users or nil
      if users == 0 and not client.attached_buffers[vim.fn.bufnr(doc.file)] then
        client:notify("textDocument/didClose", { textDocument = { uri = uri } })
      end
    end
  end
  local function document(file, done)
    local buf = vim.fn.bufnr(file)
    if buf ~= -1 and vim.api.nvim_buf_is_loaded(buf) then
      local root, kind_of, language = blocks.tree(buf)
      return done(root and buffer_document(buf, file, root, kind_of, language))
    end
    local filetype = vim.filetype.match({ filename = file })
    local language = filetype and vim.treesitter.language.get_lang(filetype)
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
    uri_of = vim.uri_from_fname,
    path_of = vim.uri_to_fname,
    attach_file = attach_file,
    document = document,
    search = search,
    project_root = deps.project_root,
    project_files = project_files,
    byte_index = vim.str_byteindex,
    utf_index = vim.str_utfindex,
  })
  return function(request, done)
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
end

return M
