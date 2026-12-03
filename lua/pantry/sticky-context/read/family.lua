local M = {}

M.declared = function(doc, fn, text_of)
  if doc.language == "rust" then
    local body = fn:parent()
    local owner = body and body:parent()
    local trait = owner and owner:type() == "impl_item" and owner:field("trait")[1]
    if trait then
      return { kind = "implements", owner = text_of(trait, doc.source) }
    end
  end
end

return M
