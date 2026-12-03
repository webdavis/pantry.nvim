return vim.tbl_extend("force", require("pantry.blocks.ecma"), {
  abstract_class_declaration = "class",
  interface_declaration = "class",
  internal_module = "class",
  module = "class",
  abstract_method_signature = "function",
  function_signature = "function",
  method_signature = "function",
  enum_declaration = "data",
  type_alias_declaration = "data",
})
