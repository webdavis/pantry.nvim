local Lsp = require("pantry.sticky-context.read.lsp")

local M = {}

local function buffer_document(buf, file, root, kind_of, language)
  return {
    buf = buf,
    file = file,
    source = buf,
    root = root,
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
  vim.uv.fs_open(file, "r", 0, function(err, fd)
    if err then
      return vim.schedule(function()
        done(nil)
      end)
    end
    local function finish(text)
      vim.uv.fs_close(fd, function()
        vim.schedule(function()
          done(text)
        end)
      end)
    end
    vim.uv.fs_fstat(fd, function(stat_err, stat)
      if stat_err or stat.type ~= "file" or stat.size == 0 then
        return finish(nil)
      end
      vim.uv.fs_read(fd, stat.size, 0, function(read_err, text)
        finish(not read_err and text or nil)
      end)
    end)
  end)
end

local function search(doc, word, done)
  local root = vim.fs.root(doc.file, ".git")
  if not root or vim.fn.executable("rg") == 0 then
    return done(nil)
  end
  local process = vim.system(
    { "rg", "--files-with-matches", "--null", "--fixed-strings", "--word-regexp", "--", word, root },
    { timeout = 2000 },
    vim.schedule_wrap(function(result)
      done((result.code == 0 or result.code == 1) and vim.split(result.stdout, "\0", { trimempty = true }) or nil)
    end)
  )
  return function()
    process:kill(15)
  end
end

M.new = function(blocks)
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
    read_file(file, function(text)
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
    document = document,
    search = search,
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
