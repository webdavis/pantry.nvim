local search = require("pantry.ansible.project.core.search")
local tree = require("pantry.ansible.project.core.tree")
local words = require("pantry.ansible.project.core.words")

local M = {}

local MAX_DEPTH = 20

local with = function(labels, label)
  local copy = vim.list_extend({}, labels)
  if label and not vim.tbl_contains(copy, label) then
    copy[#copy + 1] = label
  end
  return copy
end

local source_of = function(args)
  local text = tree.text(args)
  if text then
    local form = tree.free_form(text)
    return form.file or form.name or (not text:find("=") and text) or nil
  end
  return tree.text(tree.get(args, "file")) or tree.text(tree.get(args, "name"))
end

local walk_list, add_role

local add = function(state, row)
  state.rows[#state.rows + 1] = row
end

local walk_task = function(state, ctx, node, labels)
  if tree.get(node, "block") then
    local inner = with(labels, tree.get(node, "when") and "conditional")
    walk_list(state, ctx, tree.get(node, "block"), inner)
    walk_list(state, ctx, tree.get(node, "rescue"), with(inner, "rescue"))
    walk_list(state, ctx, tree.get(node, "always"), with(inner, "always"))
    return
  end
  local pair = words.module_of(node)
  if not pair then
    return
  end
  local module, args = pair.key.text, pair.value
  labels = with(labels, tree.get(node, "when") and "conditional")
  local short = tree.short(module)
  local from = { path = ctx.path, playbook = ctx.playbook }
  local source = source_of(args)
  if short == "import_tasks" and source and not tree.templated(source) then
    local found = search.file(state.idx.project, from, source, "tasks").found
    if found and state.depth < MAX_DEPTH then
      state.depth = state.depth + 1
      walk_list(state, { path = found, role = ctx.role }, state.idx.trees[found], labels)
      state.depth = state.depth - 1
      return
    end
  elseif short == "import_role" and source and not tree.templated(source) then
    local tasks_from = tree.text(tree.get(args, "tasks_from")) or tree.free_form(tree.text(args) or "").tasks_from
    if add_role(state, from, source, labels, tasks_from) then
      return
    end
  elseif short == "include_tasks" or short == "include_role" then
    local what = short == "include_role" and "role " or ""
    add(state, {
      kind = "runtime",
      text = ("runtime include %s%s"):format(what, source or "?"),
      path = ctx.path,
      row = node.row,
      labels = labels,
    })
    return
  end
  local name = tree.text(tree.get(node, "name")) or module
  add(state, {
    kind = "task",
    text = (ctx.role and (ctx.role .. " : ") or "") .. name,
    path = ctx.path,
    row = node.row,
    labels = labels,
  })
end

walk_list = function(state, ctx, list, labels)
  for _, item in ipairs(tree.items(list)) do
    if item.kind == "map" then
      walk_task(state, ctx, item, labels)
    end
  end
end

local entry_name = function(entry)
  return tree.text(entry) or tree.text(tree.get(entry, "role")) or tree.text(tree.get(entry, "name"))
end

add_role = function(state, from, name, labels, tasks_from)
  if tree.templated(name) or state.depth >= MAX_DEPTH then
    return false
  end
  local dir = search.role(state.idx.project, from, name).found
  if not dir then
    add(state, { kind = "missing", text = ("role %s (not found)"):format(name), path = from.path, labels = labels })
    return true
  end
  state.depth = state.depth + 1
  local meta = search.role_entry(state.idx.project, dir, "meta")
  for _, dependency in ipairs(tree.items(tree.get(state.idx.trees[meta or ""], "dependencies"))) do
    local dependency_name = entry_name(dependency)
    if dependency_name then
      add_role(state, { path = meta }, dependency_name, labels)
    end
  end
  local tasks = search.tasks_file(state.idx.project, dir, tasks_from)
  if tasks then
    walk_list(state, { path = tasks, role = vim.fs.basename(dir) }, state.idx.trees[tasks], labels)
  end
  state.depth = state.depth - 1
  return true
end

local walk_playbook

local walk_play = function(state, path, play)
  local hosts = tree.text(tree.get(play, "hosts")) or ""
  add(
    state,
    { kind = "play", text = tree.text(tree.get(play, "name")) or ("hosts: " .. hosts), path = path, row = play.row }
  )
  if not tree.is_false(tree.get(play, "gather_facts")) then
    add(state, { kind = "automatic", text = "Gathering Facts", labels = {} })
  end
  local ctx = { path = path, playbook = true }
  walk_list(state, ctx, tree.get(play, "pre_tasks"), {})
  for _, entry in ipairs(tree.items(tree.get(play, "roles"))) do
    local name = entry_name(entry)
    if name and not add_role(state, ctx, name, with({}, tree.get(entry, "when") and "conditional")) then
      add(state, { kind = "runtime", text = "role " .. name, path = path, row = entry.row, labels = {} })
    end
  end
  walk_list(state, ctx, tree.get(play, "tasks"), {})
  walk_list(state, ctx, tree.get(play, "post_tasks"), {})
end

walk_playbook = function(state, path)
  for _, item in ipairs(tree.items(state.idx.trees[path])) do
    local imported = tree.text(tree.get(item, "import_playbook") or tree.get(item, "ansible.builtin.import_playbook"))
    if imported then
      local found = not tree.templated(imported)
        and search.file(state.idx.project, { path = path, playbook = true }, imported, "playbook").found
      if found and state.depth < MAX_DEPTH then
        state.depth = state.depth + 1
        walk_playbook(state, found)
        state.depth = state.depth - 1
      else
        add(
          state,
          { kind = "missing", text = ("playbook %s (not found)"):format(imported), path = path, row = item.row }
        )
      end
    elseif item.kind == "map" then
      walk_play(state, path, item)
    end
  end
end

M.rows = function(idx, path)
  local state = { idx = idx, rows = {}, depth = 0 }
  local kind = idx.kinds[path]
  local role = search.role_of(idx.project, path)
  if kind == "playbook" then
    walk_playbook(state, path)
  elseif role and role.part == "tasks" and vim.fs.basename(path):match("^main%.ya?ml$") then
    add_role(state, { path = path }, role.dir, {})
  else
    walk_list(state, { path = path, role = role and role.name }, idx.trees[path], {})
  end
  return state.rows
end

return M
