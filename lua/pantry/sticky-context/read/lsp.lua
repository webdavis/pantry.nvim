local Search = require("pantry.sticky-context.read.caller_search")
local calls = require("pantry.sticky-context.read.calls")
local elixir = require("pantry.sticky-context.read.elixir_family")
local family = require("pantry.sticky-context.read.family")
local hover = require("pantry.sticky-context.read.hover")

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

local function count_owners(deps, doc, fn, encoding, result, select_node, done)
  local grouped, references = locations(result)
  local pending = 1
  local count, files = 0, 0
  local own = position(fn)
  local function finish()
    pending = pending - 1
    if pending == 0 then
      done(count, files, references)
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
            local node = select_node(origin, row, col)
            if node then
              local key = position(calls.enclosing(origin, node))
              if not seen[key] and (file ~= doc.file or key ~= own) then
                seen[key] = true
                count = count + 1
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

local function read_references(deps, doc, fn, encoding, result, done)
  count_owners(deps, doc, fn, encoding, result, calls.at, function(count, files, references)
    done({ references = references, callers = { count = count, files = files } })
  end)
end

local IMPLEMENTATIONS = {
  elixir = true,
  go = true,
  javascript = true,
  python = true,
  rust = true,
  swift = true,
  tsx = true,
  typescript = true,
}

local function read_implementations(deps, doc, fn, encoding, result, done)
  local method_at = function(origin, row, col)
    local node = origin.root:named_descendant_for_range(row, col, row, col + 1)
    return calls.enclosing(origin, node)
  end
  count_owners(deps, doc, fn, encoding, result, method_at, function(count)
    done({ implementations = count })
  end)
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
      local row = place.line
      local col = deps.byte_index(origin.line(row), encoding, place.character, false)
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

M.new = function(deps)
  local search = Search.new(deps)
  return function(doc, fn, done)
    local clients = deps.clients(doc.buf)
    local function supporting(method)
      for _, client in ipairs(clients) do
        if client.name ~= "bashls" and client:supports_method(method, doc.buf) then
          return client
        end
      end
    end

    local pending, values = 1, { family = family.declared(doc, fn, deps.text_of) }
    local function finish(found)
      for key, value in pairs(found) do
        values[key] = value
      end
      pending = pending - 1
      if pending == 0 then
        done(values)
      end
    end
    local name = calls.declaration(fn)
    if doc.language == "bash" then
      if name then
        local _, count = calls.count_by_name(doc, deps.text_of(name, doc.source), fn, deps.text_of)
        values.callers = { count = count, files = 1 }
      end
    else
      local ref_method = "textDocument/references"
      local refs = name and supporting(ref_method)
      if refs then
        pending = pending + 1
        request(deps, refs, ref_method, doc, name, { includeDeclaration = false }, function(result)
          read_references(deps, doc, fn, refs.offset_encoding, result, finish)
        end)
      elseif name and #clients == 0 then
        pending = pending + 1
        search(doc, fn, name, finish)
      end

      local definition = supporting("textDocument/definition")
      if definition and definition.root_dir then
        pending = pending + 1
        read_callees(deps, definition, doc, fn, finish)
      end

      local impl_method = "textDocument/implementation"
      local go = doc.language == "go"
      local go_concrete = go and fn:type() == "method_declaration"
      local impl = name
        and IMPLEMENTATIONS[doc.language]
        and (not go or go_concrete or fn:type() == "method_elem")
        and supporting(impl_method)
      if impl then
        pending = pending + 1
        request(deps, impl, impl_method, doc, name, nil, function(result)
          if go_concrete then
            local function find(origin, at, reply)
              reply(family.go_interface(origin, at, deps.text_of))
            end
            match_location(deps, doc, impl.offset_encoding, result, find, function(found)
              finish({ family = found })
            end)
          else
            read_implementations(deps, doc, fn, impl.offset_encoding, result, finish)
          end
        end)
      end

      if not values.family and name and definition then
        pending = pending + 1
        local resolve = function(origin, node, match, reply)
          request(deps, definition, "textDocument/definition", origin, node, nil, function(result)
            match_location(deps, origin, definition.offset_encoding, result, match, reply)
          end)
        end
        family.inherited(doc, fn, name, deps.text_of, resolve, function(found)
          finish({ family = found })
        end)
      end

      local elixir_method = doc.language == "elixir" and not values.family and name
      local hover_target = elixir_method or hover.target(fn, doc.language, name)
      local hover_method = "textDocument/hover"
      local client = hover_target and supporting(hover_method)
      if client then
        pending = pending + 1
        request(deps, client, hover_method, doc, hover_target, nil, function(result)
          if elixir_method then
            local owner = elixir.from_hover(result)
            finish({ family = owner and { kind = "implements", owner = owner } or nil })
          else
            finish({ return_type = hover.return_type(result, doc.language) })
          end
        end)
      end
    end
    finish({})
  end
end

return M
