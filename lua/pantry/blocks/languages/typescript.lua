return vim.tbl_extend("force", require("pantry.blocks.languages.javascript"), {
  abstract_class_declaration = "class",
  interface_declaration = "class",
  abstract_method_signature = "function",
  function_signature = "function",
  method_signature = "function",
})
