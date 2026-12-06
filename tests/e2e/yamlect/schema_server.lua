local M = {}

M.expect = function(actual, expected)
  if not vim.deep_equal(actual, expected) then
    error(("Expected %s, got %s"):format(vim.inspect(expected), vim.inspect(actual)), 2)
  end
end

M.settle = function()
  local settled = false
  vim.schedule(function()
    settled = true
  end)
  assert(vim.wait(500, function()
    return settled
  end, 2))
end

M.workspace = function()
  local root = vim.fn.tempname()
  vim.fn.mkdir(root .. "/.git", "p")
  return function(name, lines)
    local path = root .. "/" .. name
    vim.fn.writefile(lines, path)
    vim.cmd.edit(vim.fn.fnameescape(path))
    return vim.api.nvim_get_current_buf()
  end
end

M.new = function(name, opts)
  opts = opts or {}
  local maps = {}
  local respond_shutdown
  local function cmd(dispatchers)
    local closing = false
    local function close()
      if not closing then
        closing = true
        dispatchers.on_exit(0, 0)
      end
    end
    return {
      request = function(method, _, respond)
        if method == "initialize" then
          vim.schedule(function()
            respond(nil, { capabilities = { textDocumentSync = { openClose = true, change = 1 } } })
          end)
        elseif method == "shutdown" then
          if opts.hold_shutdown then
            respond_shutdown = respond
          else
            vim.schedule(function()
              respond(nil, vim.NIL)
            end)
          end
        end
        return true
      end,
      notify = function(method, params)
        if method == "json/schemaAssociations" then
          maps[#maps + 1] = vim.json.encode(params)
        elseif method == "exit" then
          close()
        end
        return true
      end,
      is_closing = function()
        return closing
      end,
      terminate = close,
    }
  end

  return {
    maps = maps,
    binding = function(buf, schema)
      return vim.json.encode({ [schema or "kubernetes"] = { vim.uri_from_bufnr(buf) } })
    end,
    attach = function(buf)
      local id = assert(vim.lsp.start({ name = name, cmd = cmd, settings = opts.settings }, {
        bufnr = buf,
        reuse_client = function()
          return false
        end,
      }))
      assert(
        vim.wait(500, function()
          return vim.lsp.buf_is_attached(buf, id)
        end, 2),
        "server did not attach"
      )
      M.settle()
      return assert(vim.lsp.get_client_by_id(id))
    end,
    finish_shutdown = function(client)
      assert(respond_shutdown)(nil, vim.NIL)
      assert(
        vim.wait(500, function()
          return not vim.lsp.get_client_by_id(client.id)
        end, 2),
        "server did not exit"
      )
      M.settle()
    end,
  }
end

return M
