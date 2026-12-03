(
  (function_declaration
    name: [
      (identifier)
      (dot_index_expression
        field:
          (identifier))
    ] @name)
  (#match?
    @name
    "^[a-z]"))
