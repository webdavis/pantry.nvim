local t = require("test.testutil")

local M = {}

local tracked = setmetatable({}, { __mode = "k" })

M.track = function(instance, name)
  tracked[instance] = name
  return instance
end

local survivors = function()
  if jit then
    jit.flush()
  end
  collectgarbage()
  collectgarbage()
  local names = vim.tbl_values(tracked)
  table.sort(names)
  tracked = setmetatable({}, { __mode = "k" })
  return names
end

M.fail_on_survivors = function()
  t.after_each(function()
    t.eq({}, survivors())
  end)
end

local keymap_modes = { "n", "x", "s", "o", "i", "c", "t", "l" }

local neovim_owned = function(group)
  return group ~= nil and vim.startswith(group, "nvim.")
end

local editor_state = function()
  local found = {}
  local add = function(label)
    found[label] = true
  end
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    add(("buffer %d %s"):format(buf, vim.api.nvim_buf_get_name(buf)))
  end
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    add("window " .. win)
  end
  for _, tab in ipairs(vim.api.nvim_list_tabpages()) do
    add("tabpage " .. tab)
  end
  for _, autocmd in ipairs(vim.api.nvim_get_autocmds({})) do
    if not neovim_owned(autocmd.group_name) then
      add(("autocmd %s %s %s"):format(autocmd.id, autocmd.event, autocmd.group_name or ""))
    end
  end
  for _, group in ipairs(vim.split(vim.trim(vim.fn.execute("augroup")), "%s+")) do
    if not neovim_owned(group) then
      add("augroup " .. group)
    end
  end
  for name in pairs(vim.api.nvim_get_commands({ builtin = false })) do
    add("command " .. name)
  end
  for _, mode in ipairs(keymap_modes) do
    for _, map in ipairs(vim.api.nvim_get_keymap(mode)) do
      add(("keymap %s %s"):format(mode, map.lhs))
    end
    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
      for _, map in ipairs(vim.api.nvim_buf_get_keymap(buf, mode)) do
        add(("keymap %s %s in buffer %d"):format(mode, map.lhs, buf))
      end
    end
  end
  for name, value in pairs(vim.fn.eval("g:")) do
    add(("g:%s = %s"):format(name, vim.inspect(value)))
  end
  return found
end

local changes_since = function(before)
  local changed = {}
  for label in pairs(editor_state()) do
    if not before.state[label] then
      table.insert(changed, label)
    end
  end
  for key, value in pairs(before.vim) do
    if rawget(vim, key) ~= value then
      table.insert(changed, ("vim.%s replaced"):format(key))
    end
  end
  table.sort(changed)
  return changed
end

local fail_on_changes = function(file, body)
  return function()
    local before = { state = editor_state(), vim = vim._copy(vim) }
    body()
    t.teardown(function()
      t.eq({}, changes_since(before), "Left behind by " .. file)
    end)
  end
end

M.fail_files_with_changes = function()
  local describe = t.describe
  t.describe = function(name, body)
    local caller = debug.getinfo(2, "S")
    if caller.what == "main" then
      return describe(name, fail_on_changes(vim.fn.fnamemodify(caller.source:sub(2), ":."), body))
    end
    return describe(name, body)
  end
end

return M
