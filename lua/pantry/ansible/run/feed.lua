local M = {}

local decode = function(line)
  local decoded, event = pcall(vim.json.decode, line, { luanil = { object = true, array = true } })
  return decoded and type(event) == "table" and event or nil
end

M.listen = function(path, handlers)
  local server = assert(vim.uv.new_pipe(false))
  local clients = {}
  local bound, problem = server:bind(path)
  if not bound then
    server:close()
    return nil, problem
  end
  server:listen(1, function()
    local client = assert(vim.uv.new_pipe(false))
    server:accept(client)
    clients[#clients + 1] = client
    local pending = ""
    client:read_start(function(_, data)
      if not data then
        client:close()
        vim.schedule(handlers.on_end)
        return
      end
      pending = pending .. data
      local events = {}
      for line in pending:gmatch("([^\n]*)\n") do
        events[#events + 1] = decode(line)
      end
      pending = pending:match("[^\n]*$")
      vim.schedule(function()
        for _, event in ipairs(events) do
          handlers.on_event(event)
        end
      end)
    end)
  end)
  return function()
    for _, client in ipairs(clients) do
      if not client:is_closing() then
        client:close()
      end
    end
    server:close()
    os.remove(path)
  end
end

return M
