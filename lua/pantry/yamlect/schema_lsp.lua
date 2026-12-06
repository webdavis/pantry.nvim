local associations = require("pantry.yamlect.schema_associations")

local M = {}
local method = "json/schemaAssociations"
local client_name = "yamlls"

M.new = function(deps)
  local api, lsp = deps.api, deps.lsp
  local sent, pending = deps.sent or {}, {}
  local empty = deps.empty_dict()

  local function live_client(id)
    local client = lsp.get_client_by_id(id)
    if client and not client:is_stopped() then
      return client
    end
    sent[id] = nil
  end

  local function sync(id)
    local client = live_client(id)
    if not client then
      return
    end
    local wanted
    for buf in pairs(client.attached_buffers) do
      if api.nvim_buf_is_loaded(buf) then
        local decision = deps.get_decision(buf)
        local schema = decision and decision.schema
        if schema then
          wanted = wanted or {}
          wanted[deps.uri_from_bufnr(buf)] = schema
        end
      end
    end
    local map = associations.changed(sent[id], wanted or empty)
    if map then
      sent[id] = client:notify(method, wanted and map or empty) and wanted or nil
    end
  end

  local function flush()
    if pending then
      local ready = pending
      pending = {}
      for id in pairs(ready) do
        sync(id)
      end
    end
  end

  local function queue(id)
    if not next(pending) then
      -- Attach and detach events run before Neovim updates the client's attached buffers.
      deps.schedule(flush)
    end
    pending[id] = true
  end

  local function refresh(buf)
    if pending then
      for _, client in ipairs(lsp.get_clients({ name = client_name, bufnr = buf })) do
        queue(client.id)
      end
    end
  end

  local group = api.nvim_create_augroup("pantry.yamlect.schemas", { clear = false })
  local clients = api.nvim_create_autocmd({ "LspAttach", "LspDetach" }, {
    group = group,
    callback = function(event)
      local id = event.data.client_id
      local client = lsp.get_client_by_id(id)
      if client and client.name == client_name then
        queue(id)
      end
    end,
  })
  local renames = api.nvim_create_autocmd("BufFilePost", {
    group = group,
    callback = function(event)
      refresh(event.buf)
    end,
  })
  for id in pairs(sent) do
    queue(id)
  end

  return {
    refresh = refresh,
    for_buffer = function(buf)
      if not next(sent) then
        return
      end
      local uri
      for _, client in ipairs(lsp.get_clients({ name = client_name, bufnr = buf })) do
        local bindings = sent[client.id]
        if bindings then
          uri = uri or deps.uri_from_bufnr(buf)
          if bindings[uri] then
            return bindings[uri]
          end
        end
      end
    end,
    disable = function(keep_sent)
      pending = nil
      pcall(api.nvim_del_autocmd, clients)
      pcall(api.nvim_del_autocmd, renames)
      if keep_sent then
        return sent
      end
      for id in pairs(sent) do
        local client = live_client(id)
        if client then
          client:notify(method, empty)
        end
      end
    end,
  }
end

return M
