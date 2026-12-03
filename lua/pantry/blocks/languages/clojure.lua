local kinds = {
  ns = "section",
  definterface = "class",
  defprotocol = "class",
  defrecord = "class",
  deftype = "class",
  defn = "function",
  ["defn-"] = "function",
  defmacro = "function",
  defmethod = "function",
  fn = "function",
  ["if"] = "condition",
  ["if-let"] = "condition",
  ["if-not"] = "condition",
  ["if-some"] = "condition",
  when = "condition",
  ["when-let"] = "condition",
  ["when-not"] = "condition",
  ["when-some"] = "condition",
  case = "condition",
  cond = "condition",
  condp = "condition",
  try = "condition",
  loop = "loop",
  ["for"] = "loop",
  doseq = "loop",
  dotimes = "loop",
  ["while"] = "loop",
}

local function form_head(node, text_of)
  local head = node:field("value")[1]
  if not head or head:type() ~= "sym_lit" then
    return nil
  end
  local namespace = head:field("namespace")[1]
  if namespace and text_of(namespace) ~= "clojure.core" then
    return nil
  end
  return text_of(head:field("name")[1])
end

local function is_quoted(node, text_of)
  local unquotes = 0
  local parent = node:parent()
  while parent do
    local node_type = parent:type()
    if node_type == "quoting_lit" or node_type == "list_lit" and form_head(parent, text_of) == "quote" then
      return true
    end
    if node_type == "syn_quoting_lit" then
      if unquotes == 0 then
        return true
      end
      unquotes = unquotes - 1
    elseif node_type == "unquoting_lit" or node_type == "unquote_splicing_lit" then
      unquotes = unquotes + 1
    end
    parent = parent:parent()
  end
  return false
end

return {
  list_lit = function(node, text_of)
    local kind = kinds[form_head(node, text_of)]
    if kind and is_quoted(node, text_of) then
      return "data"
    end
    return kind or "block"
  end,
  anon_fn_lit = function(node, text_of)
    return is_quoted(node, text_of) and "data" or "function"
  end,
  map_lit = "data",
  ns_map_lit = "data",
  vec_lit = "data",
  set_lit = "data",
  read_cond_lit = "condition",
  splicing_read_cond_lit = "condition",
}
