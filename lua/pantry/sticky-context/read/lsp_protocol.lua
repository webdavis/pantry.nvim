local M = {}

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

local function request(deps, client, method, doc, node, context, done)
  local row, col = node:start()
  local character = deps.utf_index(doc.line(row), client.offset_encoding, col, false)
  local uri = deps.uri_of(doc.file)
  local detach, buf
  if deps.attach_file then
    detach, buf = deps.attach_file(client, doc, uri)
  end
  local function release()
    if detach then
      detach()
      detach = nil
    end
  end
  local function finish(result)
    release()
    done(result)
  end
  local sent, id = client:request(method, {
    textDocument = { uri = uri },
    position = { line = row, character = character },
    context = context,
  }, function(err, result)
    finish(not err and result or nil)
  end, buf or doc.buf)
  if not sent then
    finish(nil)
  else
    return function()
      release()
      if id then
        client:cancel_request(id)
      end
    end
  end
end

local function byte_position(deps, doc, encoding, place)
  local row = place.line
  return row, deps.byte_index(doc.line(row), encoding, place.character, false)
end

local function match_location(deps, doc, encoding, result, match, done)
  local list = {}
  for uri, places in pairs(locations(result)) do
    if uri:sub(1, 7) == "file://" then
      for _, place in pairs(places) do
        list[#list + 1] = { file = deps.path_of(uri), line = place.line, character = place.character }
      end
    end
  end
  table.sort(list, function(a, b)
    if a.file ~= b.file then
      return a.file < b.file
    end
    if a.line ~= b.line then
      return a.line < b.line
    end
    return a.character < b.character
  end)
  local index = 0
  local function next_place(found)
    index = index + 1
    local place = list[index]
    if found or not place then
      return done(found)
    end
    local function inspect(origin)
      if not origin then
        return next_place()
      end
      local row, col = byte_position(deps, origin, encoding, place)
      local node = origin.root:named_descendant_for_range(row, col, row, col + 1)
      match(origin, node, next_place)
    end
    if place.file == doc.file then
      inspect(doc)
    else
      deps.document(place.file, inspect)
    end
  end
  next_place()
end

M.locations = locations
M.byte_position = byte_position
M.request = function(deps, client, method, doc, node, context, done)
  deps.run(function(reply)
    return request(deps, client, method, doc, node, context, reply)
  end, done)
end
M.match_location = match_location

return M
