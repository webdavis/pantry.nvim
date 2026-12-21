local complete = require("pantry.ansible.core.complete")
local keys = require("pantry.keys")
local target = require("pantry.ansible.core.target")

local M = {}

local NAME = "pantry.ansible"

local BUILTIN = {
  gf = function()
    vim.api.nvim_feedkeys((vim.v.count > 0 and vim.v.count or "") .. "gf", "ni", false)
  end,
  K = function(buf)
    if #vim.lsp.get_clients({ bufnr = buf, method = "textDocument/hover" }) > 0 then
      vim.lsp.buf.hover()
    else
      vim.api.nvim_feedkeys("K", "ni", false)
    end
  end,
}

local earlier = function(buf, key)
  local found = vim.api.nvim_buf_call(buf, function()
    return vim.fn.maparg(key, "n", false, true)
  end)
  if not next(found) then
    return BUILTIN[key]
  end
  local feed = function(keys)
    vim.api.nvim_feedkeys(keys, found.noremap == 1 and "n" or "m", false)
  end
  return function()
    if found.expr ~= 1 and found.callback then
      found.callback()
    elseif found.expr ~= 1 then
      feed(vim.keycode(found.rhs))
    elseif found.callback then
      local keys = found.callback() or ""
      feed(found.replace_keycodes == 1 and vim.keycode(keys) or keys)
    else
      feed(vim.api.nvim_eval(found.rhs))
    end
  end
end

M.new = function(spec)
  local jar = {}
  local actions, known, lookups = {}, { enabled = true, keys = true }, {}
  local options = vim.tbl_keys(spec.options)
  table.sort(options)
  for _, name in ipairs(options) do
    known[name] = true
  end
  local parts = spec.parts
  for _, part in ipairs(parts) do
    for name, action in pairs(part.actions) do
      actions[name] = action
    end
    for name, call in pairs(part.api or {}) do
      jar[name] = call
    end
    for key, find in pairs(part.lookups or {}) do
      lookups[key] = lookups[key] or {}
      table.insert(lookups[key], find)
    end
  end
  local names = vim.tbl_keys(actions)
  table.sort(names)

  local enabled = false
  local attached = {}
  local group, command

  local validate = function(opts)
    vim.validate(NAME, opts, "table")
    for field in pairs(opts) do
      vim.validate(NAME .. "." .. tostring(field), field, function(value)
        return known[value] == true
      end, "a known option")
    end
    vim.validate(NAME .. ".enabled", opts.enabled, "boolean", true)
    vim.validate(NAME .. ".keys", opts.keys, "table", true)
    for lhs, name in pairs(opts.keys or {}) do
      local path = ("%s.keys[%s]"):format(NAME, lhs)
      keys.validate_lhs(path, lhs)
      vim.validate(path, name, function(value)
        return actions[value] ~= nil
      end, "one of " .. table.concat(names, ", "))
    end
    for _, name in ipairs(options) do
      spec.options[name].validate(NAME .. "." .. name, opts[name])
    end
  end

  local resolve = function(opts)
    local config = { keys = {} }
    for _, name in ipairs(options) do
      config[name] = spec.options[name].default
    end
    return vim.tbl_extend("force", config, opts)
  end

  local config = resolve({})

  local perform = function(name)
    actions[name].run(vim.api.nvim_get_current_buf())
  end

  local each_part = function(hook, buf)
    for _, part in ipairs(parts) do
      if part[hook] then
        part[hook](buf)
      end
    end
  end

  local detach = function(buf)
    if attached[buf] then
      attached[buf].unmap()
      attached[buf] = nil
      each_part("detach", buf)
    end
  end

  local acts_in = function(buf)
    local path = vim.api.nvim_buf_get_name(buf)
    local vault = vim.b[buf].pantry_ansible_vault == true
    return (vim.bo[buf].buftype == "" or vault and vim.bo[buf].buftype == "acwrite")
      and path ~= ""
      and target.acts_in({
        path = path,
        type = vim.b[buf].yamlect_type,
        project = vim.fs.root(path, "ansible.cfg") ~= nil,
        vault = vault,
      })
  end

  local attach = function(buf)
    if not acts_in(buf) then
      detach(buf)
      return
    end
    if attached[buf] then
      return
    end
    local keymaps = keys.new()
    for lhs, name in pairs(config.keys) do
      keymaps.map(actions[name].modes or "n", lhs, function()
        perform(name)
      end, { buffer = buf, desc = "ansible: " .. actions[name].desc })
    end
    for key, finds in pairs(lookups) do
      local otherwise = earlier(buf, key)
      keymaps.map("n", key, function()
        for _, find in ipairs(finds) do
          if find(buf) then
            return
          end
        end
        otherwise(buf)
      end, { buffer = buf, desc = "ansible: " .. key })
    end
    attached[buf] = keymaps
    each_part("attach", buf)
  end

  jar.is_enabled = function()
    return enabled
  end

  local teardown = function(carry)
    for buf in pairs(attached) do
      detach(buf)
    end
    if group then
      vim.api.nvim_del_augroup_by_id(group)
      group = nil
    end
    local current = vim.api.nvim_get_commands({ builtin = false }).Ansible
    if command and current and current.callback == command then
      vim.api.nvim_del_user_command("Ansible")
    end
    command = nil
    for _, part in ipairs(parts) do
      part.disable(carry)
    end
    config, enabled = resolve({}), false
  end

  jar.disable = function()
    teardown(false)
  end

  jar.setup = function(opts)
    opts = opts == nil and {} or opts
    validate(opts)
    teardown(opts.enabled ~= false)
    if opts.enabled == false then
      return
    end
    config, enabled = resolve(opts), true
    for _, part in ipairs(parts) do
      part.setup(config)
    end
    command = function(call)
      if not actions[call.args] then
        local message = ("ansible: no action %q. The actions are %s"):format(call.args, table.concat(names, ", "))
        vim.notify(message, vim.log.levels.ERROR)
        return
      end
      perform(call.args)
    end
    vim.api.nvim_create_user_command("Ansible", command, {
      nargs = 1,
      desc = "Run an Ansible action",
      complete = function(_, line, column)
        return complete.words(names, line:sub(1, column):match("^%S+%s+(.*)$") or "")
      end,
    })
    group = vim.api.nvim_create_augroup(NAME, {})
    vim.api.nvim_create_autocmd({ "BufEnter", "FileType" }, {
      group = group,
      callback = function(event)
        attach(event.buf)
      end,
    })
    vim.api.nvim_create_autocmd({ "BufDelete", "BufWipeout" }, {
      group = group,
      callback = function(event)
        detach(event.buf)
      end,
    })
    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
      if vim.api.nvim_buf_is_loaded(buf) then
        attach(buf)
      end
    end
  end

  jar.health = function()
    vim.health.start("ansible")
    if not enabled then
      vim.health.ok("ansible is set up and off")
      return
    end
    vim.health.ok("ansible is on")
    for _, part in ipairs(parts) do
      part.health(vim.health)
    end
  end

  return jar
end

return M
