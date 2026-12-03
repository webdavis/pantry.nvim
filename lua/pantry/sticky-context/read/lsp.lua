local calls = require("pantry.sticky-context.read.calls")

local M = {}

local function position(node)
  if node then
    local row, col = node:start()
    return row .. ":" .. col
  end
  return "file"
end

local function locations(result)
  local by_uri = {}
  local count = 0
  if type(result) ~= "table" then
    return by_uri, count
  end
  for _, location in ipairs(result.uri and { result } or result) do
    local uri = location.uri or location.targetUri
    local range = location.range or location.targetSelectionRange
    local start = range and range.start
    if type(uri) == "string" and start and type(start.line) == "number" and type(start.character) == "number" then
      local places = by_uri[uri] or {}
      by_uri[uri] = places
      local key = start.line .. ":" .. start.character
      if not places[key] then
        places[key] = start
        count = count + 1
      end
    end
  end
  return by_uri, count
end

local function read_references(deps, doc, fn, encoding, result, done)
  local grouped, references = locations(result)
  local pending = 1
  local callers, files = 0, 0
  local own = position(fn)
  local function finish()
    pending = pending - 1
    if pending == 0 then
      done({ references = references, callers = { count = callers, files = files } })
    end
  end
  for uri, places in pairs(grouped) do
    if uri:sub(1, 7) == "file://" then
      pending = pending + 1
      local file = deps.path_of(uri)
      local function inspect(origin)
        if origin then
          local seen = {}
          for _, place in pairs(places) do
            local row = place.line
            local col = deps.byte_index(origin.line(row), encoding, place.character, false)
            local call = calls.at(origin, row, col)
            if call then
              local key = position(calls.enclosing(origin, call))
              if not seen[key] and (file ~= doc.file or key ~= own) then
                seen[key] = true
                callers = callers + 1
              end
            end
          end
          if next(seen) then
            files = files + 1
          end
        end
        finish()
      end
      if file == doc.file then
        inspect(doc)
      else
        deps.document(file, inspect)
      end
    end
  end
  finish()
end

local function request(deps, client, method, doc, node, context, done)
  local row, col = node:start()
  local character = deps.utf_index(doc.line(row), client.offset_encoding, col, false)
  local sent = client:request(method, {
    textDocument = { uri = deps.uri_of(doc.file) },
    position = { line = row, character = character },
    context = context,
  }, function(err, result)
    done(not err and result or nil)
  end, doc.buf)
  if not sent then
    done(nil)
  end
end

local function read_callees(deps, client, doc, fn, done)
  local nodes = calls.in_body(doc, fn)
  local pending, resolved = #nodes + 1, {}
  local function finish()
    pending = pending - 1
    if pending == 0 then
      local found, seen = {}, {}
      for index, node in ipairs(nodes) do
        local key = resolved[index]
        if key and not seen[key] then
          seen[key] = true
          found[#found + 1] = deps.text_of(node, doc.source)
        end
      end
      done({ callees = found })
    end
  end
  local prefix = client.root_dir:gsub("/+$", "") .. "/"
  for index, node in ipairs(nodes) do
    request(deps, client, "textDocument/definition", doc, node, nil, function(result)
      for uri, places in pairs(locations(result)) do
        if uri:sub(1, 7) == "file://" and deps.path_of(uri):sub(1, #prefix) == prefix then
          local key = next(places)
          if not resolved[index] or uri .. key < resolved[index] then
            resolved[index] = uri .. key
          end
        end
      end
      finish()
    end)
  end
  finish()
end

M.new = function(deps)
  return function(doc, fn, done)
    local clients = deps.clients(doc.buf)
    local function supporting(method)
      for _, client in ipairs(clients) do
        if client.name ~= "bashls" and client:supports_method(method, doc.buf) then
          return client
        end
      end
    end

    local pending, values = 1, {}
    local function finish(found)
      for key, value in pairs(found) do
        values[key] = value
      end
      pending = pending - 1
      if pending == 0 then
        done(values)
      end
    end
    if doc.language ~= "bash" then
      local name = calls.name(fn:field("name")[1])
      local ref_method = "textDocument/references"
      local refs = name and supporting(ref_method)
      if refs then
        pending = pending + 1
        request(deps, refs, ref_method, doc, name, { includeDeclaration = false }, function(result)
          read_references(deps, doc, fn, refs.offset_encoding, result, finish)
        end)
      end

      local definition = supporting("textDocument/definition")
      if definition and definition.root_dir then
        pending = pending + 1
        read_callees(deps, definition, doc, fn, finish)
      end
    end
    finish({})
  end
end

return M
