local Search = require("pantry.sticky-context.read.caller_search")
local calls = require("pantry.sticky-context.read.calls")
local elixir = require("pantry.sticky-context.read.elixir_family")
local family = require("pantry.sticky-context.read.family")
local hover = require("pantry.sticky-context.read.hover")
local protocol = require("pantry.sticky-context.read.lsp_protocol")
local Work = require("pantry.sticky-context.read.lsp_work")

local locations = protocol.locations
local request = protocol.request
local match_location = protocol.match_location

local M = {}

local function position(node)
  if node then
    local row, col = node:start()
    return row .. ":" .. col
  end
  return "file"
end

M.name_of = function(deps, origin, owner)
  if not owner then
    return calls.TOP_LEVEL
  end
  local name = calls.declaration(owner)
  return name and deps.text_of(name, origin.source)
end

-- Puts the callers in this file first, then the other files by path, each in source order.
M.names_in_order = function(callers, file)
  table.sort(callers, function(a, b)
    if a.file ~= b.file then
      return a.file == file or (b.file ~= file and a.file < b.file)
    end
    return a.row < b.row
  end)
  local names = {}
  for _, caller in ipairs(callers) do
    names[#names + 1] = caller.name
  end
  return names
end

local function count_owners(deps, doc, fn, encoding, result, select_node, done)
  local grouped, references = locations(result)
  local pending = 1
  local count, files, callers = 0, 0, {}
  local own = position(fn)
  local function finish()
    pending = pending - 1
    if pending == 0 then
      done(count, files, references, M.names_in_order(callers, doc.file))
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
            local row, col = protocol.byte_position(deps, origin, encoding, place)
            local node = select_node(origin, row, col)
            if node then
              local owner = calls.enclosing(origin, node)
              local key = position(owner)
              if not seen[key] and (file ~= doc.file or key ~= own) then
                seen[key] = true
                count = count + 1
                callers[#callers + 1] =
                  { file = file, row = owner and owner:start() or -1, name = M.name_of(deps, origin, owner) }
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
  count_owners(deps, doc, fn, encoding, result, calls.at, function(count, files, references, names)
    done({ references = references, callers = { count = count, files = files, names = names } })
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

local function read_callees(deps, client, doc, fn, root, done)
  local nodes = calls.in_body(doc, fn, deps.text_of)
  local pending, resolved, paths = #nodes + 1, {}, {}
  local prefix = root:gsub("/+$", "") .. "/"
  local function finish()
    pending = pending - 1
    if pending ~= 0 then
      return
    end
    if not next(paths) then
      return done({})
    end
    deps.run(function(reply)
      return deps.project_files(root, paths, reply)
    end, function(tracked)
      local found, seen = {}, {}
      for index, node in ipairs(nodes) do
        local key
        for _, definition in ipairs(resolved[index] or {}) do
          if tracked[definition.path] and (not key or definition.key < key) then
            key = definition.key
          end
        end
        if key and not seen[key] then
          seen[key] = true
          found[#found + 1] = deps.text_of(node, doc.source)
        end
      end
      done({ callees = found })
    end)
  end
  for index, node in ipairs(nodes) do
    request(deps, client, "textDocument/definition", doc, node, nil, function(result)
      for uri, places in pairs(locations(result)) do
        local path = uri:sub(1, 7) == "file://" and deps.path_of(uri)
        if path and path:sub(1, #prefix) == prefix then
          path = path:sub(#prefix + 1)
          paths[path] = true
          local definitions = resolved[index] or {}
          resolved[index] = definitions
          for key in pairs(places) do
            definitions[#definitions + 1] = { path = path, key = uri .. ":" .. key }
          end
        end
      end
      finish()
    end)
  end
  finish()
end

M.new = function(adapters)
  return function(doc, fn, done)
    local work = Work.new()
    local deps = setmetatable({
      run = work.run,
      document = function(file, reply)
        work.run(function(settle)
          return adapters.document(file, settle)
        end, reply)
      end,
      search = function(source, word, reply)
        work.run(function(settle)
          return adapters.search(source, word, settle)
        end, reply)
      end,
    }, { __index = adapters })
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
        local _, count, names = calls.count_by_name(doc, deps.text_of(name, doc.source), fn, deps.text_of)
        values.callers = { count = count, files = 1, names = names }
      end
      values.callees = calls.declared_callees(doc, fn, deps.text_of)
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
        Search.new(deps)(doc, fn, name, finish)
      end

      local definition = supporting("textDocument/definition")
      local root = definition and deps.project_root(doc.file)
      if root then
        pending = pending + 1
        read_callees(deps, definition, doc, fn, root, finish)
      elseif not definition then
        values.callees = calls.declared_callees(doc, fn, deps.text_of)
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

      local elixir_method = doc.language == "elixir"
        and not values.family
        and elixir.can_hover(doc, fn, deps.text_of)
        and name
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
    return work.cancel
  end
end

return M
