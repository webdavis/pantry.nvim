local calls = require("pantry.sticky-context.read.calls")
local elixir = require("pantry.sticky-context.read.elixir_family")

local M = {}

M.declared = function(doc, fn, text_of)
  if doc.language == "elixir" then
    local owner = elixir.declared(fn, function(node)
      return text_of(node, doc.source)
    end)
    return owner and { kind = "implements", owner = owner } or nil
  elseif doc.language == "rust" then
    local body = fn:parent()
    local owner = body and body:parent()
    local trait = owner and owner:type() == "impl_item" and owner:field("trait")[1]
    if trait then
      return { kind = "implements", owner = text_of(trait, doc.source) }
    end
  end
end

local JS = { abstract_class_declaration = true, class = true, class_declaration = true, interface_declaration = true }
local OWNERS = {
  javascript = JS,
  python = { class_definition = true },
  ruby = { class = true, module = true },
  swift = { class_declaration = true, protocol_declaration = true },
  tsx = JS,
  typescript = JS,
}

local containers = {
  class_heritage = true,
  extends_clause = true,
  extends_type_clause = true,
  implements_clause = true,
}

local function base_name(node)
  if node:type() == "generic_type" then
    node = node:field("name")[1]
  elseif node:type() == "subscript" then
    node = node:field("value")[1]
  elseif node:type() == "user_type" then
    local leaf
    for child in node:iter_children() do
      if child:type() == "type_identifier" then
        leaf = child
      end
    end
    return leaf
  end
  return calls.name(node)
end

local function base_nodes(doc, owner, text_of)
  local bases = {}
  local function collect(node)
    if containers[node:type()] then
      for child in node:iter_children() do
        if child:named() then
          collect(child)
        end
      end
    else
      local name = base_name(node)
      if name then
        bases[#bases + 1] = name
      end
    end
  end
  if doc.language == "python" then
    local supers = owner:field("superclasses")[1]
    if supers then
      for child in supers:iter_children() do
        if child:named() and child:type() ~= "keyword_argument" and child:type() ~= "comment" then
          collect(child)
        end
      end
    end
  elseif doc.language == "ruby" then
    local body = owner:field("body")[1]
    if body then
      for child in body:iter_children() do
        local method = child:type() == "call" and child:field("method")[1]
        local args = method and text_of(method, doc.source) == "include" and child:field("arguments")[1]
        if args then
          for arg in args:iter_children() do
            local name = arg:named() and base_name(arg)
            if name then
              table.insert(bases, 1, name)
            end
          end
        end
      end
    end
    local superclass = owner:field("superclass")[1]
    if superclass and superclass:named_child(0) then
      collect(superclass:named_child(0))
    end
  else
    for child in owner:iter_children() do
      if child:type() == "extension" and owner:field("name")[1] then
        collect(owner:field("name")[1])
      end
      local inherited = child:type() == "inheritance_specifier" and child:field("inherits_from")[1]
      if inherited then
        collect(inherited)
      end
      if containers[child:type()] then
        collect(child)
      end
    end
  end
  return bases
end

local function direct_owner(doc, method)
  local parent = method:parent()
  if parent and parent:type() == "decorated_definition" then
    parent = parent:parent()
  end
  local owner = parent and parent:parent()
  return owner and OWNERS[doc.language][owner:type()] and owner or nil
end

M.go_interface = function(doc, at, text_of)
  if doc.language ~= "go" then
    return nil
  end
  local method = calls.enclosing(doc, at)
  if not method or method:type() ~= "method_elem" then
    return nil
  end
  local interface = method:parent():parent()
  local name = interface and interface:type() == "type_spec" and interface:field("name")[1]
  if name then
    return { kind = "implements", owner = text_of(name, doc.source) }
  end
end

local function method_key(doc, method, name, text_of)
  local key = text_of(name, doc.source)
  if OWNERS[doc.language] == JS then
    for child in method:iter_children() do
      if child:type() == "static" then
        return "static " .. key
      end
    end
  end
  if doc.language ~= "swift" then
    return key
  end
  local labels = {}
  for child in method:iter_children() do
    if child:type() == "parameter" then
      local label = child:field("external_name")[1] or child:field("name")[1]
      labels[#labels + 1] = (label and text_of(label, doc.source) or "_") .. ":"
    end
  end
  return key .. "(" .. table.concat(labels) .. ")"
end

local function has_method(doc, owner, key, text_of)
  local body = owner:field("body")[1]
  if not body then
    return false
  end
  for child in body:iter_children() do
    local method = child:type() == "decorated_definition" and child:field("definition")[1] or child
    local name = doc.kind_of(method) == "function" and calls.name(method:field("name")[1])
    if name and method_key(doc, method, name, text_of) == key then
      return true
    end
  end
end

local function relation(doc, owner, key, text_of)
  local name = owner:field("name")[1]
  if not name then
    return nil
  end
  local supers = doc.language == "python" and owner:field("superclasses")[1]
  local interface = owner:type() == "interface_declaration"
    or owner:type() == "protocol_declaration"
    or supers and text_of(supers, doc.source):find("%f[%w]Protocol%f[%W]")
  return {
    kind = interface and "implements" or "overrides",
    owner = text_of(name, doc.source),
    method = key,
    separator = doc.language == "ruby" and "#" or nil,
  }
end

M.inherited = function(doc, fn, name, text_of, resolve, done)
  if doc.language == "elixir" then
    return elixir.inherited(doc, fn, text_of, resolve, done)
  end
  local owners = OWNERS[doc.language]
  local owner = name and owners and direct_owner(doc, fn)
  if not owner then
    return done(nil)
  end
  local key = text_of(name, doc.source)
  if key == "__init__" or key == "constructor" or key == "initialize" then
    return done(nil)
  end
  local method = method_key(doc, fn, name, text_of)
  local source = doc.language == "swift" and doc.line(fn:start())
  local protocol_only = source and not source:find("%f[%w]override%f[%W]")
  local row, col = owner:start()
  local seen = { [doc.file .. ":" .. row .. ":" .. col] = true }
  local function walk(origin, class, depth, finish)
    local bases = base_nodes(origin, class, text_of)
    local index = 0
    local function next_base(found)
      index = index + 1
      if found or not bases[index] or depth == 8 then
        return finish(found)
      end
      resolve(origin, bases[index], function(target, at, reply)
        local target_owners = OWNERS[target.language]
        if not target_owners then
          return reply(nil)
        end
        while at and not target_owners[at:type()] do
          at = at:parent()
        end
        if not at then
          return reply(nil)
        end
        local row, col = at:start()
        local id = target.file .. ":" .. row .. ":" .. col
        if seen[id] then
          return reply(nil)
        end
        seen[id] = true
        if (not protocol_only or at:type() == "protocol_declaration") and has_method(target, at, method, text_of) then
          return reply(relation(target, at, key, text_of))
        end
        walk(target, at, depth + 1, reply)
      end, next_base)
    end
    next_base()
  end
  walk(doc, owner, 0, done)
end

return M
