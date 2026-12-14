local inventory = require("pantry.ansible.project.core.inventory")
local jinja = require("pantry.ansible.project.core.jinja")
local search = require("pantry.ansible.project.core.search")
local tree = require("pantry.ansible.project.core.tree")
local words = require("pantry.ansible.project.core.words")

local M = {}

M.LEVELS = {
  "role defaults",
  "inventory group vars",
  "inventory group_vars/all",
  "playbook group_vars/all",
  "inventory group_vars",
  "playbook group_vars",
  "inventory host vars",
  "inventory host_vars",
  "playbook host_vars",
  "play vars",
  "play vars_prompt",
  "play vars_files",
  "role vars",
  "block vars",
  "task vars",
  "include_vars",
  "set_fact",
  "register",
  "role params",
  "include params",
}

M.rank = {}
for rank, level in ipairs(M.LEVELS) do
  M.rank[level] = rank
end
M.rank.register = M.rank.set_fact

local FILE_MODULES = { template = "template", copy = "copy", file = "file" }

local spot = function(idx, path, node, what)
  if idx.borrowed and idx.borrowed[path] then
    idx.spots[path] = vim.list_extend({}, idx.spots[path])
    idx.borrowed[path] = nil
  end
  idx.spots[path] = idx.spots[path] or {}
  table.insert(
    idx.spots[path],
    { row = node.row, col = node.col, end_col = node.end_col, end_row = node.end_row, what = what }
  )
end

local define = function(idx, path, key, value, level)
  local text = tree.text(value)
  idx.defs[#idx.defs + 1] = {
    name = key.text,
    path = path,
    row = key.row,
    col = key.col,
    level = level,
    vault = value ~= nil and value.tag == "!vault",
    value = text and vim.split(text, "\n")[1] or (value and (value.kind == "map" and "{…}" or "[…]") or ""),
  }
  spot(idx, path, key, { kind = "variable", name = key.text })
end

local define_all = function(idx, path, node, level)
  for _, pair in ipairs(tree.pairs(node)) do
    define(idx, path, pair.key, pair.value, level)
  end
end

local file_ref = function(idx, ctx, node, source, kind, optional)
  if not source or source == "" then
    return
  end
  local ref = {
    path = ctx.path,
    row = node.row,
    col = node.col,
    end_col = node.end_col,
    source = source,
    kind = kind,
    from = { path = ctx.path, playbook = ctx.playbook },
    templated = tree.templated(source),
    optional = optional,
    handlers = ctx.handlers,
  }
  idx.refs[#idx.refs + 1] = ref
  spot(idx, ctx.path, node, { kind = "file", ref = ref })
end

local role_ref = function(idx, ctx, node, name, tasks_from)
  if not name then
    return
  end
  local ref = {
    path = ctx.path,
    row = node.row,
    col = node.col,
    end_col = node.end_col,
    name = name,
    from = { path = ctx.path, playbook = ctx.playbook },
    templated = tree.templated(name),
    tasks_from = tasks_from,
  }
  idx.roles[#idx.roles + 1] = ref
  spot(idx, ctx.path, node, { kind = "role", ref = ref })
end

local add_tags = function(idx, node)
  for _, tag in ipairs(tree.scalars(node)) do
    for name in tag.text:gmatch("[^,%s]+") do
      idx.tags[name] = true
    end
  end
end

local role_entry = function(idx, ctx, node)
  if node.kind == "scalar" then
    role_ref(idx, ctx, node, node.text)
    return
  end
  for _, pair in ipairs(tree.pairs(node)) do
    local key = pair.key.text
    if key == "role" or key == "name" then
      role_ref(idx, ctx, pair.value, tree.text(pair.value))
    elseif key == "vars" then
      define_all(idx, ctx.path, pair.value, "role params")
    elseif key == "tags" then
      add_tags(idx, pair.value)
    elseif not words.ROLE_ENTRY[key] then
      define(idx, ctx.path, pair.key, pair.value, "role params")
    end
  end
end

local module_args = function(idx, ctx, module, key, args)
  local short = tree.short(module)
  local text = tree.text(args)
  local form = text and tree.free_form(text) or {}
  if words.TASK_INCLUDES[short] then
    file_ref(idx, ctx, args or key, text and (form.file or text) or tree.text(tree.get(args, "file")), "tasks")
  elseif words.ROLE_INCLUDES[short] then
    local name = tree.get(args, "name")
    local tasks_from = tree.text(tree.get(args, "tasks_from")) or form.tasks_from
    role_ref(idx, ctx, name or args or key, tree.text(name) or form.name, tasks_from)
  elseif short == "include_vars" then
    local file = tree.get(args, "file") or tree.get(args, "dir")
    file_ref(
      idx,
      ctx,
      file or args or key,
      tree.text(file) or form.file or form.dir or (text and not text:find("=") and text),
      "vars"
    )
    local name = tree.get(args, "name")
    if name then
      define(idx, ctx.path, name, nil, "include_vars")
    end
  elseif FILE_MODULES[short] then
    local src = tree.get(args, "src")
    local remote = tree.is_true(tree.get(args, "remote_src")) or form.remote_src == "true" or form.remote_src == "yes"
    file_ref(idx, ctx, src or args or key, tree.text(src) or form.src, FILE_MODULES[short], short == "file" or remote)
  elseif short == "set_fact" then
    for _, pair in ipairs(tree.pairs(args)) do
      if pair.key.text ~= "cacheable" then
        define(idx, ctx.path, pair.key, pair.value, "set_fact")
      end
    end
    for name in pairs(form) do
      if name ~= "cacheable" then
        local at = { text = name, row = args.row, col = args.col, end_row = args.end_row, end_col = args.end_col }
        define(idx, ctx.path, at, nil, "set_fact")
      end
    end
  end
end

local add_handler = function(idx, path, node)
  local name = tree.get(node, "name")
  local handler = { name = tree.text(name), path = path, row = node.row, col = node.col, listen = {} }
  for _, listen in ipairs(tree.scalars(tree.get(node, "listen"))) do
    handler.listen[#handler.listen + 1] = listen.text
    spot(idx, path, listen, { kind = "handler_def", name = listen.text })
  end
  handler.end_col = name and name.end_col or node.end_col
  handler.role = (search.role_of(idx.project, path) or {}).name
  idx.handlers[#idx.handlers + 1] = handler
  if name then
    spot(idx, path, name, { kind = "handler_def", name = name.text })
  end
end

local walk_tasks

local walk_task = function(idx, ctx, node)
  if node.kind ~= "map" then
    return
  end
  local module, include = words.module_of(node), false
  for _, pair in ipairs(node.pairs) do
    local key = pair.key.text
    if key == "block" or key == "rescue" or key == "always" then
      walk_tasks(idx, ctx, pair.value)
    elseif pair == module then
      spot(idx, ctx.path, pair.key, { kind = "module", name = key })
      include = words.TASK_INCLUDES[tree.short(key)] or words.ROLE_INCLUDES[tree.short(key)]
      module_args(idx, ctx, key, pair.key, pair.value)
    elseif words.TASK[key] or key:match("^with_") then
      spot(idx, ctx.path, pair.key, { kind = "keyword", name = key })
    end
  end
  local vars_level = tree.get(node, "block") and "block vars" or include and "include params" or "task vars"
  define_all(idx, ctx.path, tree.get(node, "vars"), vars_level)
  add_tags(idx, tree.get(node, "tags"))
  local register = tree.get(node, "register")
  if register and register.kind == "scalar" then
    define(idx, ctx.path, register, nil, "register")
  end
  local loop_control = tree.get(node, "loop_control")
  for _, key in ipairs({ "loop_var", "index_var" }) do
    local name = tree.text(tree.get(loop_control, key))
    if name then
      idx.locals[name] = true
    end
  end
  for _, notify in ipairs(tree.scalars(tree.get(node, "notify"))) do
    idx.notifies[#idx.notifies + 1] = {
      name = notify.text,
      path = ctx.path,
      row = notify.row,
      col = notify.col,
      end_col = notify.end_col,
      templated = tree.templated(notify.text),
    }
    spot(idx, ctx.path, notify, { kind = "handler", name = notify.text })
  end
  if ctx.handlers then
    add_handler(idx, ctx.path, node)
  end
end

walk_tasks = function(idx, ctx, node)
  for _, item in ipairs(tree.items(node)) do
    walk_task(idx, ctx, item)
  end
end

local vars_files = function(idx, ctx, node)
  for _, item in ipairs(tree.items(node)) do
    if item.kind == "scalar" then
      file_ref(idx, ctx, item, item.text, "vars_files")
    else
      for _, choice in ipairs(tree.scalars(item)) do
        file_ref(idx, ctx, choice, choice.text, "vars_files", true)
      end
    end
  end
end

local walk_play = function(idx, path, node)
  local ctx = { path = path, playbook = true }
  if node.kind ~= "map" then
    return
  end
  for _, pair in ipairs(node.pairs) do
    local key = pair.key.text
    if tree.short(key) == "import_playbook" or tree.short(key) == "include_playbook" then
      spot(idx, path, pair.key, { kind = "module", name = key })
      file_ref(idx, ctx, pair.value or pair.key, tree.text(pair.value), "playbook")
    elseif words.PLAY[key] then
      spot(idx, path, pair.key, { kind = "keyword", name = key })
    end
  end
  local hosts = tree.get(node, "hosts")
  if hosts and hosts.kind == "scalar" then
    spot(idx, path, hosts, { kind = "hosts", pattern = hosts.text })
  end
  define_all(idx, path, tree.get(node, "vars"), "play vars")
  for _, prompt in ipairs(tree.items(tree.get(node, "vars_prompt"))) do
    local _, name = tree.get(prompt, "name")
    if name then
      define(idx, path, name.value, nil, "play vars_prompt")
    end
  end
  vars_files(idx, ctx, tree.get(node, "vars_files"))
  add_tags(idx, tree.get(node, "tags"))
  for _, entry in ipairs(tree.items(tree.get(node, "roles"))) do
    role_entry(idx, ctx, entry)
  end
  for _, section in ipairs({ "pre_tasks", "tasks", "post_tasks" }) do
    walk_tasks(idx, ctx, tree.get(node, section))
  end
  walk_tasks(idx, { path = path, playbook = true, handlers = true }, tree.get(node, "handlers"))
end

local is_playbook = function(node)
  for _, item in ipairs(tree.items(node)) do
    if
      tree.get(item, "hosts")
      or tree.get(item, "import_playbook")
      or tree.get(item, "ansible.builtin.import_playbook")
    then
      return true
    end
  end
  return false
end

M.classify = function(project, file, inventories)
  if inventories[file.path] then
    return "inventory"
  end
  local role = search.role_of(project, file.path)
  if role then
    return "role_" .. role.part
  elseif file.path:find("/host_vars/", 1, true) then
    return "host_vars"
  elseif file.path:find("/group_vars/", 1, true) then
    return "group_vars"
  elseif file.tree and file.tree.kind == "seq" then
    if is_playbook(file.tree) then
      return "playbook"
    end
    return file.path:find("/handlers/", 1, true) and "handlers" or "tasks"
  elseif file.tree and file.tree.kind == "map" then
    return "vars"
  end
  return "other"
end

local scan_uses
scan_uses = function(idx, path, node, key, parent_key)
  if not node then
    return
  end
  if node.kind == "scalar" then
    if node.tag == "!vault" then
      return
    end
    local bare = words.BARE[key] or (key == "var" and parent_key and tree.short(parent_key) == "debug")
    for name in pairs(jinja.locals(node.text)) do
      idx.locals[name] = true
    end
    for _, piece in ipairs(node.raw or {}) do
      for _, use in ipairs(jinja.uses(piece.text, bare)) do
        local found = { name = use.name, path = path, row = piece.row, col = piece.col + use.start - 1 }
        found.end_col, found.guarded = piece.col + use.stop, use.guarded
        idx.uses[#idx.uses + 1] = found
        spot(idx, path, found, { kind = "variable", name = use.name })
      end
    end
  elseif node.kind == "seq" then
    for _, item in ipairs(node.items) do
      scan_uses(idx, path, item, key, parent_key)
    end
  else
    for _, pair in ipairs(node.pairs) do
      scan_uses(idx, path, pair.value, pair.key.text, key)
    end
  end
end

local scan_template = function(idx, template)
  for name in pairs(jinja.locals(table.concat(template.lines, "\n"))) do
    idx.locals[name] = true
  end
  for row, line in ipairs(template.lines) do
    for _, use in ipairs(jinja.uses(line, false)) do
      local found = { name = use.name, path = template.path, row = row - 1, col = use.start - 1, end_col = use.stop }
      found.guarded = use.guarded
      idx.uses[#idx.uses + 1] = found
      spot(idx, template.path, found, { kind = "variable", name = use.name })
    end
  end
end

local group_level = function(path, inventory_dirs, kind)
  local dir = path:match("^(.*)/" .. kind .. "/")
  local name = path:sub(#dir + #kind + 3):match("^[^/.]+")
  local side = inventory_dirs[dir] and "inventory " or "playbook "
  if kind == "group_vars" and name == "all" then
    return side .. "group_vars/all"
  end
  return side .. kind
end

local vars_level = function(file, kind, inventory_dirs, referenced, loose)
  if kind == "role_defaults" then
    return "role defaults"
  elseif kind == "role_vars" then
    return "role vars"
  elseif kind == "group_vars" or kind == "host_vars" then
    return group_level(file.path, inventory_dirs, kind)
  elseif kind == "vars" then
    if referenced[file.path] then
      return referenced[file.path]
    elseif loose or file.path:find("/vars/", 1, true) then
      return "play vars_files"
    end
  end
  return nil
end

local empty = function(project)
  return {
    project = project,
    spots = {},
    refs = {},
    roles = {},
    defs = {},
    uses = {},
    notifies = {},
    handlers = {},
    locals = {},
    tags = {},
  }
end

M.inventories = function(project)
  local inventories, inventory_dirs = {}, {}
  for _, source in ipairs(project.inventory) do
    inventories[source.path] = true
    inventory_dirs[source.dir or vim.fs.dirname(source.path)] = true
  end
  return inventories, inventory_dirs
end

-- What one file adds to the index. It depends only on the file and its kind, so it can be kept while the file stays.
M.part = function(project, file, kind)
  local idx = empty(project)
  if kind == "template" then
    scan_template(idx, file)
    return idx
  end
  local handlers = kind == "role_handlers" or kind == "handlers"
  local ctx = { path = file.path, playbook = kind == "playbook", handlers = handlers }
  if kind == "playbook" then
    for _, play in ipairs(tree.items(file.tree)) do
      walk_play(idx, file.path, play)
    end
  elseif kind == "tasks" or kind == "role_tasks" or handlers then
    walk_tasks(idx, ctx, file.tree)
  elseif kind == "role_meta" then
    for _, entry in ipairs(tree.items(tree.get(file.tree, "dependencies"))) do
      role_entry(idx, ctx, entry)
    end
  end
  if kind ~= "inventory" then
    scan_uses(idx, file.path, file.tree)
  end
  return idx
end

local LISTS = { "refs", "roles", "defs", "uses", "notifies", "handlers" }

-- Joins the parts of every file, given as { file = , kind = , part = } in the order of the files, and resolves what
-- one file names in another.
M.assemble = function(project, parts)
  local idx = empty(project)
  idx.kinds, idx.trees, idx.encrypted, idx.borrowed = {}, {}, false, {}
  local _, inventory_dirs = M.inventories(project)
  for _, entry in ipairs(parts) do
    local file, part = entry.file, entry.part
    idx.kinds[file.path], idx.trees[file.path] = entry.kind, file.tree
    idx.encrypted = idx.encrypted or file.encrypted == true
    for path, spots in pairs(part.spots) do
      idx.spots[path], idx.borrowed[path] = spots, true
    end
    for _, name in ipairs(LISTS) do
      vim.list_extend(idx[name], part[name])
    end
    for name in pairs(part.locals) do
      idx.locals[name] = true
    end
    for name in pairs(part.tags) do
      idx.tags[name] = true
    end
  end
  local referenced, loose = {}, false
  for _, ref in ipairs(idx.refs) do
    local found = not ref.templated and search.file(project, ref.from, ref.source, ref.kind) or { candidates = {} }
    ref.candidates, ref.found = found.candidates, found.found
    loose = loose or (ref.templated and (ref.kind == "vars" or ref.kind == "vars_files"))
    if ref.found and ref.kind == "vars" then
      referenced[ref.found] = "include_vars"
    elseif ref.found and ref.kind == "vars_files" then
      referenced[ref.found] = "play vars_files"
    end
  end
  for _, ref in ipairs(idx.refs) do
    if ref.handlers and ref.found and idx.kinds[ref.found] == "tasks" then
      for _, item in ipairs(tree.items(idx.trees[ref.found])) do
        if item.kind == "map" then
          add_handler(idx, ref.found, item)
        end
      end
    end
  end
  for _, ref in ipairs(idx.roles) do
    local found = not ref.templated and search.role(project, ref.from, ref.name) or { candidates = {} }
    ref.candidates, ref.found = found.candidates, found.found
  end
  for _, file in ipairs(project.files) do
    local level = vars_level(file, idx.kinds[file.path], inventory_dirs, referenced, loose)
    if level then
      define_all(idx, file.path, file.tree, level)
    end
  end
  idx.inventory = inventory.read(project.inventory)
  for _, def in ipairs(idx.inventory.vars) do
    def.value = def.value or ""
    idx.defs[#idx.defs + 1] = def
    spot(
      idx,
      def.path,
      { row = def.row, col = def.col, end_col = def.col + #def.name },
      { kind = "variable", name = def.name }
    )
  end
  idx.borrowed = nil
  return idx
end

M.build = function(project)
  local inventories = M.inventories(project)
  local parts = {}
  for _, file in ipairs(project.files) do
    local kind = M.classify(project, file, inventories)
    parts[#parts + 1] = { file = file, kind = kind, part = M.part(project, file, kind) }
  end
  for _, template in ipairs(project.templates) do
    parts[#parts + 1] = { file = template, kind = "template", part = M.part(project, template, "template") }
  end
  return M.assemble(project, parts)
end

return M
