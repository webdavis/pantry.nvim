local function branch_kind(node)
  local parent = node:parent()
  local parent_type = parent:type()
  if parent_type == "ctrl_if" then
    local branch = parent:field("else_block")[1]
    return branch and branch:id() == node:id() and "condition" or nil
  end
  if parent_type == "ctrl_try" then
    local branch = parent:field("catch_branch")[1]
    return branch and branch:id() == node:id() and "block" or nil
  end
end

return {
  decl_module = "class",
  decl_def = "function",
  val_closure = function(node)
    return branch_kind(node) or "function"
  end,
  block = branch_kind,
  decl_export = "block",
  ctrl_for = "loop",
  ctrl_loop = "loop",
  ctrl_while = "loop",
  ctrl_if = "condition",
  ctrl_match = "condition",
  match_arm = "condition",
  default_arm = "condition",
  ctrl_try = "block",
  val_list = "data",
  val_record = "data",
  val_table = "data",
}
